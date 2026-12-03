return function(call)
    local progression = {}
    local samples, retry_at = {}, {}
    local curve, curve_retry = nil, 0
    local pending, next_read = nil, 0

    local function fetch(service, method, done, ...)
        local request = call(service,method,...)
        if request then
            call(call(request,"next",done),"catch",function() done(nil) end)
        else
            done(nil)
        end
    end

    function progression.capture(id, data, now)
        if type(id)~="string" or id=="" or type(data)~="table" then return end
        local xp, level = tonumber(data.currentXp), tonumber(data.currentLevel)
        if not xp or not level or not (xp>=0 and xp<math.huge and level>=1 and level<math.huge) then return end
        if not samples[id] or samples[id].at<=now then
            samples[id] = {xp=xp,level=level,at=now}
        end
    end

    function progression.load_curve(service_for, now)
        if curve or now<curve_retry then return end
        local service = service_for()
        if not service then
            curve_retry = now+3
            return
        end
        local deadline = now+30
        curve_retry = deadline
        fetch(service,"get_xp_table",function(values)
            if curve_retry~=deadline or type(values)~="table" or #values<2 then return end
            local cap = #values
            local total, previous = tonumber(values[cap]), tonumber(values[cap-1])
            if total and previous and total<math.huge and total>previous and previous>=0 then
                curve = {cap=cap,total=total,step=total-previous}
            end
        end,"character")
    end

    function progression.observe(service, id, level, now)
        if not service or not curve or level<curve.cap or type(id)~="string" or id=="" or now<next_read then return end
        local sample = samples[id]
        if (sample and now-sample.at<120) or now<(retry_at[id] or 0) or (pending and now<pending.deadline) then return end
        local request = {deadline=now+12}
        pending, next_read, retry_at[id] = request,now+1,now+40
        fetch(service,"get_progression",function(data)
            if pending~=request then return end
            pending = nil
            progression.capture(id,data,now)
        end,"character",id)
    end

    function progression.level(id)
        local sample = samples[id]
        if not curve or not sample or sample.level<curve.cap or sample.xp<curve.total then return end
        return sample.level+math.floor((sample.xp-curve.total)/curve.step)
    end

    return progression
end
