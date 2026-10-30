local VoxCasterProfiles = {}

local profiles = {
	veteran = {
		setting_id = "class_veteran",
		aliases = {"veteran"},
		target_templates = {"Marking %s, keep it clean", "Squad, move on %s, stay sharp"},
		presets = {
			gg = {"Admirable performance, squad", "Solid showing out there, operatives", "Squad held together, that's what counts", "Clean work in the field"}, nt = {"Good effort under pressure, squad", "Close one, squad, keep your heads"}, hello = {"Signing on, squad", "Vox check, squad sound off"},
			cya = {"Returning to the Mourningstar. Stay safe.", "See you on the next deployment."}, thanks = {"Assistance noted. Good work, operative.", "Thanks, soldier. I owe you one."},
			affirmative = {"Affirmative. Moving now.", "Orders received and understood."}, negative = {"Negative. That won't hold.", "Cannot comply with that order."},
			apology = {"My fault, squad. Correcting now.", "Apologies, operative. That was on me."}, praise = {"For the Emperor. Hold the line.", "The Emperor protects, but good discipline helps."},
			welcome = {"Any time, operative.", "We watch each other's backs."}, afk = {"Stepping away from vox. Hold discipline.", "Away from station. Cover the line."}, brb = {"Back shortly. Keep comms clean.", "Returning in a moment. Maintain formation."}, move = {"Move, squad. No stragglers.", "Advance at pace. Keep it tight."},
		},
	},
	zealot = {
		setting_id = "class_zealot",
		aliases = {"zealot"},
		target_templates = {"By His will, we advance to %s.", "The path to %s is revealed."},
		presets = {
			gg = {"Well fought, kindred", "Stand proud, kindred, the trial was worthy", "Faith did not falter", "Your zeal was worthy of His gaze"}, nt = {"A worthy attempt, kindred", "Thy courage did not falter"}, hello = {"Greetings, faithful. The Emperor unites us.", "Walk with faith, kindred."},
			cya = {"Until the next crusade.", "Go with the Emperor's light."}, thanks = {"Your deed honours Him.", "Blessings upon you for this aid."},
			affirmative = {"Aye, by His will.", "It shall be done."}, negative = {"I deny it.", "The Golden Throne forbids it."},
			apology = {"Forgive my failing. I shall atone.", "The fault is mine, kindred."}, praise = {"Praise the Emperor, beloved of all mankind!", "For the Golden Throne and the death of every heretic!"},
			welcome = {"I serve gladly.", "Duty requires no thanks."}, afk = {"I withdraw briefly for prayer.", "Hold fast, kindred. I step from the channel."}, brb = {"I shall return anon.", "The faithful servant returns shortly."}, move = {"Run, kindred! His work hastens us.", "Onward, faithful. No hesitation."},
		},
	},
	psyker = {
		setting_id = "class_psyker",
		aliases = {"psyker"},
		target_templates = {"The current draws us toward %s.", "I can see the path to %s."},
		presets = {
			gg = {"A pleasing pattern, siblings", "Your minds burned brightly in the dark", "The echoes approve of that effort", "A pleasing shape to the struggle"}, nt = {"A kinder future nearly touched us", "The attempt had a bright shape"}, hello = {"I hear you, kindred.", "Another voice in the chorus."},
			cya = {"Until our thoughts cross again.", "The current carries me onward."}, thanks = {"Your kindness shines in the dark.", "My gratitude, sibling."},
			affirmative = {"Yes. I have seen the path.", "The answer is yes."}, negative = {"No. That path ends badly.", "The warp recoils from it."},
			apology = {"Forgive me. The voices distracted me.", "That fault was mine."}, praise = {"My beloved says the Emperor is listening.", "Praise the Emperor, if you must. The voices already do."},
			welcome = {"Think nothing of it.", "We survive together."}, afk = {"My mind drifts elsewhere. Guard the body.", "A distant whisper calls me aside."}, brb = {"I return with the next current.", "The thread will draw me back shortly."}, move = {"The current snaps forward. Run.", "Hurry, siblings. Something follows."},
		},
	},
	ogryn = {
		setting_id = "class_ogryn",
		aliases = {"ogryn"},
		free_text_transform = true,
		case = "upper",
		terminal = "!",
		wrappers = {{"OI, MATES! ", ""}, {"LISTEN, PALS! ", ""}, {"OI! ", ""}},
		target_templates = {"OI! WE GO TO %s!", "%s MARKED, PALS!"},
		presets = {
			gg = {"GOOD SCRAP, PALS!", "PROUD OF TEAM!", "GOOD FIGHT, PALS!", "GOOD WORK, TEAM!"}, nt = {"GOOD TRY, PALS!", "YOU FOUGHT GOOD, PALS!"}, hello = {"HELLO, PALS!", "OI! GOOD TO SEE YA!"},
			cya = {"BYE, PALS!", "SEE YA AFTER NOSH!"}, thanks = {"THANKS, PAL!", "YOU'RE A GOOD UN!"},
			affirmative = {"YEP!", "RIGHT YOU ARE!"}, negative = {"NOPE!", "DON'T THINK SO!"},
			apology = {"SORRY, PAL.", "MY BAD. I'LL FIX IT."}, praise = {"I LIKE DA EMPRAH!", "EMPRAH'S THE BIGGEST BOSS!"},
			welcome = {"NO PROBLEM, PAL!", "ANY TIME!"}, afk = {"BIG MAN'S AWAY A BIT!", "WATCH ME STUFF, PALS!"}, brb = {"BACK SOON, PALS!", "JUST A MOMENT, MATES!"}, move = {"GET TO DA CHOPPA!", "RUN FAST, PALS!"},
		},
	},
	arbites = {
		setting_id = "class_arbites",
		aliases = {"adamant", "arbites", "arbitrator"},
		target_templates = {"By order of the Lex, proceed to %s.", "Proceed to %s. Compliance is required."},
		presets = {
			gg = {"Good conduct entered into the record", "Conduct noted, discipline was maintained", "Field conduct accepted for record", "Operational discipline was satisfactory"}, nt = {"Attempt entered favourably into the record", "Acceptable effort under hostile conditions"}, hello = {"Arbitrator on channel. Identify yourself.", "Lex patrol reporting for duty."},
			cya = {"Jurisdiction concluded. Patrol terminating.", "This channel is now closed."}, thanks = {"Cooperation recorded.", "Assistance acknowledged, operative."},
			affirmative = {"Authorized. Proceed.", "Compliance confirmed."}, negative = {"Request denied.", "That action is noncompliant."},
			apology = {"Procedural error acknowledged. Correction filed.", "The fault is entered into the record."}, praise = {"The Emperor is the highest authority under Imperial law.", "Praise of the Emperor is sanctioned. Resume your duties."},
			welcome = {"Civic duty requires no thanks.", "Acknowledged. Resume your duties."}, afk = {"Temporary absence logged.", "Officer away from channel. Maintain order."}, brb = {"Returning shortly. Compliance expected.", "Brief recess authorized. I will return."}, move = {"Proceed at speed. Compliance required.", "Advance now. Loitering is prohibited."},
		},
	},
	hive_scum = {
		setting_id = "class_hive_scum",
		aliases = {"broker", "hive_scum", "hivescum", "scum"},
		target_templates = {"Crew, we're hitting %s.", "%s is the play. Move."},
		presets = {
			gg = {"Good run, crew, made them work for it", "Not bad, killers, keep your heads up", "Decent showing, crew", "That's how the hive keeps breathing"}, nt = {"Nice try, crew, nearly had it", "Good effort, killers, keep moving"}, hello = {"Oi, killers.", "What's good, crew?"},
			cya = {"Catch you downhive.", "I'm gone before the enforcers show."}, thanks = {"I owe you one.", "Good looking out."},
			affirmative = {"Yeah, I'm in.", "Done deal."}, negative = {"Not a chance.", "Hard pass."},
			apology = {"Yeah, that one's on me.", "Sorry. Won't happen twice."}, praise = {"Here's to the Golden Throne keeping the heat off us.", "The Emperor knows the score."},
			welcome = {"We're square.", "Don't mention it."}, afk = {"Stepping out. Don't sell my seat.", "Off-channel a tick. Keep it quiet."}, brb = {"Back in a tick.", "Don't start the good trouble without me."}, move = {"Move it, crew. Heat's coming.", "Run now, brag later."},
		},
	},
	skitarii = {
		setting_id = "class_skitarii",
		aliases = {"cryptic", "skitarii", "skitarius"},
		machine = true,
	},
}

-- Each non-machine profile already defines two core responses per group above.
-- These additions keep every group at a broad response depth while allowing
-- selected pools to grow further when a class-specific line fits.
local preset_additions = {
	veteran = {
		gg = {"Good discipline, squad", "Strong teamwork under pressure", "We held together, that matters", "Clean teamwork, operatives", "Sound coordination, operatives", "Carry that standard forward", "Textbook composure, squad", "Warband can respect that showing", "Sound work in the field", "We kept our heads, that's worth noting", "Admirable showing, operatives", "Professional work, squad"},
		nt = {"Solid effort, squad", "Good try under pressure", "Close run, operatives", "Hold that standard and go again", "Good attempt, squad", "Regroup and carry it forward"},
		hello = {"Morning, operatives, weapons checked?", "On station and ready", "Signing on, squad", "Comms are clear, ready when you are", "Reporting for deployment", "All right team, let's get to work"},
		cya = {"Signing off. Keep your powder dry.", "Deployment complete. Heading out.", "Until the next operation, squad.", "Stand down and get some rest.", "I'll see you back aboard ship.", "Vox going dark. Stay sharp."},
		thanks = {"Much obliged, operative.", "Good support. I won't forget it.", "Timely assistance. Thank you.", "You covered me well, soldier.", "Appreciated. That's proper teamwork.", "Debt acknowledged. I'll return the favour."},
		affirmative = {"Confirmed. Executing.", "Understood. On my way.", "Copy that.", "Roger. Moving to comply.", "Acknowledged, squad.", "That's a sound plan."},
		negative = {"No. Find another approach.", "Negative, operative.", "That order is untenable.", "Can't do it. Reassess.", "Request refused. Too exposed.", "Not happening on my watch."},
		apology = {"Bad call. I accept responsibility.", "Sorry, squad. Won't repeat it.", "I misjudged that situation.", "That's my error. Stand by.", "Apologies. Discipline slipped.", "I owe the team better than that."},
		praise = {"For the Emperor and the regiment.", "The Golden Throne expects victory. Let's deliver.", "Emperor guide our aim.", "Emperor bless our blades.", "For Atoma! Hold the line!", "The regiment endures. Make every shot count."},
		welcome = {"Think nothing of it, operative.", "Part of the job.", "No debt between squadmates.", "Glad to help, soldier.", "That's what the squad is for.", "Save your thanks for extraction."},
		afk = {"Leaving the channel briefly.", "Short break from comms.", "Away from keyboard. Cover my position.", "Temporarily off station.", "Brief absence. Keep formation.", "Hold the line while I'm away."},
		brb = {"Be right back, squad.", "Returning to comms shortly.", "Back in a moment.", "Stand by. I'll rejoin shortly.", "Brief pause. Coming back.", "I'll be back on station soon."},
		move = {"Move with purpose, operatives.", "Double time, squad.", "Pick up the pace.", "Advance, advance.", "No lagging behind.", "Keep moving and stay sharp."},
	},
	zealot = {
		gg = {"Thy zeal did not falter", "The Emperor saw our fellowship", "Faith burned bright among us", "A worthy contest, kindred", "Courage was offered freely", "Let every faithful soul mark this fellowship", "The trial was met with faith", "His light found courage in us", "Faith endured where flesh faltered", "The Emperor witnessed our resolve", "Let this effort become a hymn", "Fellowship was proven in fire"},
		nt = {"Duty was honoured by the attempt", "Rise again, kindred, thy effort was worthy", "The faithful stumble only to stand stronger", "Thy courage was not wasted", "A strong attempt in His sight", "Let the next trial find us sharper"},
		hello = {"Hail, companions in righteous purpose.", "The faithful gather once more.", "Blessings upon this company.", "Stand tall, for He watches us.", "Kindred, our holy labour begins.", "I greet thee in the Emperor's name."},
		cya = {"Depart beneath His watchful gaze.", "Until duty summons us anew.", "Carry His light into the darkness.", "May thy path remain righteous.", "Our fellowship pauses, but faith endures.", "Farewell, kindred. Remain steadfast."},
		thanks = {"Thy aid is a blessing.", "The Emperor rewards such fellowship.", "My gratitude is offered freely.", "Blessed are those who aid the faithful.", "I shall remember this kindness.", "Thou hast strengthened His servant."},
		affirmative = {"Gladly, in His name.", "My faith permits no hesitation.", "So shall it be.", "I heed the call.", "The righteous path is clear.", "With conviction, I obey."},
		negative = {"Nay. I shall not.", "Such a course lacks righteousness.", "My soul rejects it.", "That path leads from His light.", "I will not sanction this.", "Faith demands another way."},
		apology = {"Pride led me astray. Forgive me.", "I repent this error.", "My judgement failed the faithful.", "Grant me leave to make amends.", "I confess this fault before thee.", "May penance cleanse my mistake."},
		praise = {"The Emperor's holy light scours the darkness!", "Let every faithful soul proclaim the Emperor's glory!", "The Emperor guides the hands of the righteous.", "Praise the Emperor upon the Golden Throne!", "Faith in the Emperor is our shield, and fury our prayer!", "By the Emperor's immortal will, we endure!"},
		welcome = {"No gratitude is needed for holy duty.", "We bear one another's burdens.", "Aid freely given honours Him.", "Thy thanks are received, kindred.", "Service is its own reward.", "Rise, and continue the Emperor's work."},
		afk = {"I step aside beneath His gaze.", "A brief vigil calls me away.", "Guard the faithful while I am absent.", "I leave the channel for a moment.", "Hold fast until I return.", "My attention turns briefly to penance."},
		brb = {"I return shortly, by His will.", "Anon I rejoin the righteous.", "My absence shall be brief.", "Keep faith. I come back soon.", "The channel shall hear me again shortly.", "I return with renewed zeal."},
		move = {"Hasten, in His name.", "Let zeal carry thy feet.", "Onward before doubt takes root.", "Run toward duty, kindred.", "The righteous do not tarry.", "Forward, by the Emperor's will."},
	},
	psyker = {
		gg = {"The pattern had a pleasing shape", "We moved beautifully, siblings", "Your thoughts held firm under pressure", "The kinder future noticed our fellowship", "Even the warp admired the pattern", "My beloved says the pattern was admirable", "The noise arranged itself nicely", "We touched the ending and remained ourselves", "The warp grudgingly respects the pattern", "Your thoughts kept their shape", "My beloved says we performed admirably", "A strangely graceful pattern, siblings"},
		nt = {"A rare and beautiful effort, siblings", "The attempt almost found the kinder future", "That thread was close to kindness", "The pattern nearly held", "We brushed the better ending", "My beloved admired the attempt"},
		hello = {"hello, siblings. your minds are very loud.", "i sensed you before i saw you.", "welcome. pay no heed to the whispering.", "our thoughts converge again.", "ah, familiar souls in an unfamiliar current.", "greetings. something beyond us is listening."},
		cya = {"farewell. try not to dream of me.", "the tides pull us apart for now.", "until the voices reunite us.", "go gently through the dark, siblings.", "i shall remember the shape of your thoughts.", "we will meet again. i have seen it."},
		thanks = {"your kindness quiets the noise.", "thank you. that future was kinder.", "i felt your aid before it arrived.", "my gratitude echoes in the immaterium.", "you have my thanks, sibling.", "even my beloved approves of you."},
		affirmative = {"yes. the current favours it.", "i shall follow that possibility.", "agreed, though the shadows object.", "the answer remains yes.", "i am already moving in that direction.", "very well. let us tempt fate."},
		negative = {"no. there is hunger on that path.", "i would rather not meet that future.", "the voices are unanimous: no.", "that possibility tastes of ash.", "i refuse, while refusal remains possible.", "no, sibling. choose another thread."},
		apology = {"i am sorry. reality slipped.", "forgive me; the warp intruded.", "that mistake belongs entirely to me.", "apologies. i followed the wrong echo.", "i did not foresee that. how embarrassing.", "my regret is sincere, despite the laughter."},
		praise = {"The Emperor's light casts very strange shadows.", "My beloved says the Emperor hears us. How reassuring.", "The Golden Throne is loud across the veil.", "Praise the Emperor; perhaps the voices will listen.", "Even the warp recoils from the Emperor's name.", "I wonder whether the Emperor dreams of us."},
		welcome = {"you are welcome, sibling.", "our debts dissolve in the same current.", "think nothing of it. truly.", "i was always going to help you.", "the kinder future required it.", "no thanks. your survival is sufficient."},
		afk = {"my thoughts wander from the channel.", "i am elsewhere for a little while.", "watch the shell while the mind drifts.", "the current pulls me aside.", "i recede from the chorus briefly.", "a whisper requires my attention."},
		brb = {"i will return with the next tide.", "back shortly, if causality permits.", "the current bends me back soon.", "i shall rejoin the chorus.", "my thoughts return in a moment.", "wait. i have seen myself coming back."},
		move = {"move before the bad future catches us.", "run, siblings. the shadows learned our names.", "the path narrows behind us.", "quickly. the echoes are impatient.", "hurry while this future remains kind.", "the current surges forward."},
	},
	ogryn = {
		gg = {"GOOD FIGHT, GOOD TEAM!", "YOU DID GOOD, PALS!", "GOOD WORK, TEAM!", "PROUD OF YOU, PALS!", "THAT WAS A PROPER SCRAP!", "GOOD SCRAP, GOOD PALS!", "TEAM DID BRILLIANT!", "PROUD OF ALL PALS!", "THAT WAS A PROPER GO!", "GOOD PALS, GOOD FIGHT!", "BIG MAN LIKED THAT SCRAP!", "TEAM DID REAL GOOD!"},
		nt = {"GOOD TRY, PALS!", "YOU FOUGHT REAL HARD!", "BIG EFFORT FROM US!", "NEARLY HAD 'EM, PALS!", "DON'T WORRY, WE GO AGAIN!", "PROUD OF TRYING, PALS!"},
		hello = {"OI MATES, HOW YA DOIN?", "HELLO, PALS!", "BIG MAN REPORTING!", "GOOD TO SEE YA, FRIENDS!", "EVERYONE READY FOR A SCRAP?", "HI! BROUGHT ME BIG GUN!"},
		cya = {"SEE YA NEXT FIGHT!", "BYE! SAVE SOME NOSH FOR ME!", "BIG MAN'S OFF NOW!", "TAKE CARE, MATES!", "SEE YA ON THE SHIP!", "BYE PALS! DON'T GET LOST!"},
		thanks = {"CHEERS, PAL!", "THANKS! THAT HELPED LOTS!", "GOOD SAVE, PAL!", "I OWE YA A RATION!", "YOU'RE MY FAVOURITE PAL TODAY!", "BIG THANKS FROM BIG MAN!"},
		affirmative = {"YEAH! LET'S DO IT!", "OKAY, BOSS!", "GOT IT! PROBABLY!", "RIGHT! I'M COMING!", "SOUNDS GOOD TO ME!", "YES! EASY PLAN!"},
		negative = {"NAH, DON'T LIKE IT!", "NO! BAD IDEA!", "CAN'T DO THAT, PAL!", "NOPE! TOO FIDDLY!", "BIG MAN SAYS NO!", "NOT GONNA, SORRY!"},
		apology = {"OOPS! SORRY, MATES!", "DIDN'T MEAN IT!", "BIG HANDS, LITTLE MISTAKE!", "SORRY! I'LL DO BETTER!", "THAT WAS ME. WHOOPS!", "DON'T BE MAD, PAL!"},
		praise = {"EMPRAH LIKES ME BEST!", "FOR DA EMPRAH!", "EMPRAH SAYS HIT 'EM HARD!", "BIG MAN FIGHTS FOR DA EMPRAH!", "PRAISE DA EMPRAH! THEN HAVE NOSH!", "EMPRAH'S WATCHING, SO LOOK BUSY!"},
		welcome = {"NO WORRIES, MATE!", "THAT'S WHAT PALS DO!", "YOU'RE WELCOME!", "HAPPY TO HELP!", "ANY TIME, PAL!", "DON'T NEED THANKS! NEED NOSH!"},
		afk = {"I'M OFF A BIT!", "WATCH ME PLACE, PALS!", "NEED QUICK NOSH!", "BIG MAN AWAY FOR A TICK!", "DON'T LET HERETICS TAKE ME SPOT!", "I GO DO THING, BACK SOON!"},
		brb = {"BE RIGHT BACK, PALS!", "COMING BACK SOON!", "BACK IN A TICK!", "DON'T WORRY, I'M RETURNING!", "SAVE ME A SPOT!", "I'LL BE BACK FAST!"},
		move = {"MOVE MOVE MOVE!", "RUN, PALS, RUN!", "HURRY UP, MATES!", "BIG MAN'S GOING FAST!", "LEG IT, PALS!", "NO DAWDLIN'!"},
	},
	arbites = {
		gg = {"Good conduct logged as acceptable", "Discipline maintained throughout engagement", "Team conduct entered favourably", "Operational conduct noted", "Composure remained within standard", "Cooperation was procedurally sound", "Field conduct accepted for filing", "Orderly effort recorded", "Hostile engagement handled within tolerances", "The Lex notes acceptable resolve", "Judgement deferred to the after-action record", "Operation effort within acceptable parameters"},
		nt = {"Attempt entered as commendable", "Effort noted despite adverse conditions", "Resolve recorded for later review", "Acceptable attempt under pressure", "Procedure nearly carried the matter", "Reattempt authorized after review"},
		hello = {"Arbitrator present. Maintain discipline.", "This channel is under Lex authority.", "Patrol unit checking in.", "Operatives, state your readiness.", "Authority established. Proceed with briefing.", "The Lex joins this operation."},
		cya = {"Patrol complete. Returning to precinct.", "Authority withdrawing from this channel.", "Proceed lawfully until next deployment.", "Record sealed. Arbitrator out.", "Jurisdiction transfers back to command.", "Maintain order in my absence."},
		thanks = {"Your assistance is entered into evidence.", "Cooperation with authority is appreciated.", "Useful conduct. Noted.", "The Lex acknowledges your service.", "Your intervention was procedurally sound.", "Commendation recorded, operative."},
		affirmative = {"Permission granted.", "Directive accepted.", "Proceed as stated.", "The action is lawful.", "Confirmed under Lex authority.", "Authorization entered."},
		negative = {"Permission withheld.", "The request lacks authority.", "Cease that proposal.", "Denied under the Lex Imperialis.", "This course is prohibited.", "Noncompliance will not be tolerated."},
		apology = {"An error of judgement is acknowledged.", "Correction entered into the official record.", "My conduct deviated from procedure.", "Responsibility accepted. Remedy pending.", "The oversight was mine.", "Formal apology submitted."},
		praise = {"The Emperor's word is the foundation of the Lex.", "Loyal observance of the Emperor is authorized.", "Praise the Golden Throne through disciplined compliance.", "The Emperor's justice admits no appeal.", "Devotion to the Emperor is acknowledged and recorded.", "Serve the Emperor by obeying His law."},
		welcome = {"Assistance is a function of lawful duty.", "No further acknowledgement is required.", "Your gratitude is entered into the record.", "The matter is settled.", "Service rendered. Resume operations.", "Cooperation benefits all loyal subjects."},
		afk = {"Temporary absence recorded.", "Authority is briefly off-channel.", "Maintain compliance during my absence.", "Patrol attention diverted briefly.", "Short recess entered into the record.", "Channel supervision suspended momentarily."},
		brb = {"Returning to channel shortly.", "Authority will resume momentarily.", "Stand by for renewed oversight.", "Brief recess ending soon.", "I will return to active monitoring.", "Compliance review resumes shortly."},
		move = {"Immediate movement authorized.", "Advance under Lex authority.", "Proceed without delay.", "Loitering is noncompliant.", "Maintain pace and formation.", "Move now. Order requires it."},
	},
	hive_scum = {
		gg = {"Good hustle, crew", "Good run, crew", "Not bad for a pack of rejects", "That was decent work", "Keep that edge for the next round", "Respect where it's due", "Hard work, pay up", "Clean enough for underhive work", "We made a proper mess of it", "Crew kept it together", "That's how you build a reputation", "Solid work, almost suspiciously solid"},
		nt = {"Nice try, crew", "Good effort, killers", "Nearly had it, keep moving", "That was close enough to brag about", "Good swing, bad luck", "Keep that hustle for the next one"},
		hello = {"Look what the sump dragged in.", "Crew's here. Let's make trouble.", "All right, killers?", "Your favourite bad influence just arrived.", "Keep your hands where I can see 'em.", "Hey, crew. Who are we robbing?"},
		cya = {"I'm out. You never saw me.", "Catch you after the heat dies down.", "Later, killers.", "Time to vanish into the crowd.", "See you at the usual dive.", "Don't let the Arbites follow you home."},
		thanks = {"Nice one. Drinks are on me.", "Cheers. I owe you a favour.", "That's solid, crew.", "Good save. Don't get sentimental.", "Appreciate it, genuinely.", "You just moved up my good list."},
		affirmative = {"Sure. Let's make it happen.", "I'm game.", "Yeah, that works.", "Deal. No take-backs.", "Count me in.", "Fine by me, crew."},
		negative = {"Nah. Find another fool.", "No deal.", "Not worth the heat.", "You couldn't pay me enough.", "That's a terrible plan, even for us.", "Pass. I like breathing."},
		apology = {"My mistake. Keep it off the record.", "Sorry, crew. Bad read.", "Yeah, I fouled that up.", "That's on me. I'll settle it.", "Didn't mean to stitch you up.", "Apologies. Must've been the chems."},
		praise = {"The Emperor protects. Still bringing a gun.", "Praise the Golden Throne and pass the ammo.", "I'm in this for myself, so keep me alive.", "Golden Throne above, underhive below.", "The Emperor provides. We redistribute.", "For the crew and the payday."},
		welcome = {"Forget it. We're even.", "No problem, just remember the favour.", "Any time the price is right.", "Crew looks after crew.", "Don't make it weird.", "Call it professional courtesy."},
		afk = {"Stepping away. Touch my kit and lose a finger.", "Off comms for a tick.", "I'm gone a minute. Act innocent.", "Keep my spot warm, crew.", "Taking a quick breather.", "Don't do anything profitable without me."},
		brb = {"Back in a tick.", "Be right back, crew.", "I'll be back before the heat finds us.", "Returning shortly. Hide the evidence.", "Two shakes and I'm back.", "Don't spend my cut while I'm gone."},
		move = {"Leg it, crew.", "Shift before the heat lands.", "Run first, loot later.", "Move like you owe someone money.", "Pick it up, killers.", "Go loud and go fast."},
	},
}

for profile_id, additions in pairs(preset_additions) do
	local profile = profiles[profile_id]
	for group_id, messages in pairs(additions) do
		local destination = profile.presets[group_id]
		for i = 1, #messages do
			destination[#destination + 1] = messages[i]
		end
	end
end

local function normalize_prose(text)
	text = text:gsub("^%s*%l", string.upper, 1)
	text = text:gsub("([.!?]%s+)(%l)", function(boundary, letter)
		return boundary .. string.upper(letter)
	end)
	return (text:gsub("%f[%a]i%f[%A]", "I"))
end

local function normalize_chat_punctuation(text)
	return (text:gsub("%.%s*$", ""))
end

for profile_id, profile in pairs(profiles) do
	if profile.presets and profile_id ~= "ogryn" then
		for _, messages in pairs(profile.presets) do
			for i = 1, #messages do
				messages[i] = normalize_prose(messages[i])
			end
		end
	end
	if profile.presets then
		for _, messages in pairs(profile.presets) do
			for i = 1, #messages do
				messages[i] = normalize_chat_punctuation(messages[i])
			end
		end
	end
	if profile.target_templates then
		for i = 1, #profile.target_templates do
			profile.target_templates[i] = normalize_chat_punctuation(profile.target_templates[i])
		end
	end
end

function VoxCasterProfiles.identify(archetype_name)
	if type(archetype_name) ~= "string" then
		return nil
	end

	local normalized = string.lower(archetype_name)
	for profile_id, profile in pairs(profiles) do
		for i = 1, #profile.aliases do
			if string.find(normalized, profile.aliases[i], 1, true) then
				return profile_id, profile
			end
		end
	end
end

VoxCasterProfiles.profiles = profiles

return VoxCasterProfiles
