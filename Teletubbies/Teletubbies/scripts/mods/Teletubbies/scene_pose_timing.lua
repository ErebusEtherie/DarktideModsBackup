-- Write owned poses after animation returns, before scene physics starts.
-- Native animation/physics callbacks are passed through unchanged.
local M={}
local frames=0
function M.install(mod,has_records,present)
    local function after_animation(world,...)
        if has_records(world)then
            present(world)
            frames=frames+1
            if frames==1 then mod:info("TB_SCENE_POSE after-animation-return before-scene-entry | world-scoped=true")end
        end
        return ...
    end
    mod:hook(World,"update_animations",function(func,world,dt,...)
        return after_animation(world,func(world,dt,...))
    end)
    mod:hook(World,"update_animations_with_callback",function(func,world,dt,callback,...)
        return after_animation(world,func(world,dt,callback,...))
    end)
end
-- No world/callback/userdata references are retained across updates.
function M.reset()end
function M.frames()return frames end
return M
