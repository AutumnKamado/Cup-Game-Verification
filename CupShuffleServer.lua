--//Variables\\--
--/ Geting some needed variables

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService("TweenService")
local DataStoreService = game:GetService("DataStoreService")

local winsStore = DataStoreService:GetDataStore("PlayerWins_v1")

local tweenInfo = TweenInfo.new(
	0.5, --// Time
	Enum.EasingStyle.Linear, --// Easing Style
	Enum.EasingDirection.Out --// Easing Direction
)

local SoundFolder = workspace:WaitForChild('Sounds')
local MapFolder = workspace:WaitForChild('Map')
local CupsFolder = MapFolder:WaitForChild('Cups')
local PositionsFolder = MapFolder:WaitForChild('Positions')
local OpenedCupsFolder = CupsFolder:WaitForChild('OpenCups')
local PingPongFolder = CupsFolder:WaitForChild('Balls')

local CorrectSound = SoundFolder:WaitForChild('Correct')
local IncorrectSound = SoundFolder:WaitForChild('InCorrect')

local GameEvent = ReplicatedStorage:WaitForChild('GameRE')

local Shuffling = false
--// decided once per shuffle so all three MoveCup calls agree on what's happening
local ShuffleTarget = nil

--// tracks each cups current slot since Number was only ever right on the first shuffle
local cupSlots = {}

-----------------

--//To Start The Game\\--
--[[
	local PlayButton = script.Parent
	local ReplicatedStorage = game:GetService('ReplicatedStorage')
	local RemoteEvent : RemoteEvent = ReplicatedStorage:WaitForChild('GameRE')

	PlayButton.MouseButton1Click:Connect(function()
		RemoteEvent:FireServer()
		PlayButton.Visible = false
	end)

	RemoteEvent.OnClientEvent:Connect(function()
		PlayButton.Visible = true
	end)
]] --// Basically simple and basic local script to start the game via the remote event.
-------------------------
--// Functions \\--

--/ Chances \--
--// Returns a 50/50 chance between true and false
local function fiftyFifty(rng)
	return rng:NextInteger(1, 2) == 1
end

--// Picks a random cup out of the three
local function oneInThree(rng)
	return rng:NextInteger(1, 3)
end
---------------

local function InitiationCup(Cup : Model, Number) --// Makes it so that the cup either goes back or infront (A or B)
	local rng = Random.new() --//variable for the 50 / 50 function
	local currentRotation = Cup.PrimaryPart.CFrame.Rotation --// my model are having issues its just not rotating right so iam fixing it
	local RandomChance = fiftyFifty(rng)

	if RandomChance then --// the random chance variable will be either 1 or 2 so if its one it will go to A
		local target = PositionsFolder:WaitForChild("A"..Number) --// Creating a variable to call it easier when we need it
		local tween = TweenService:Create(  --// i am creating a tween animation for the cup for it to go smoothly to the position 
			Cup.PrimaryPart,
			tweenInfo,
			{
				CFrame = CFrame.new(target.Position) * currentRotation
			}
		)

		tween:Play() --// Playing the tween animation
	else --// Else if the random number is 2 then it will go to B
		local target = PositionsFolder:WaitForChild("B"..Number)
		local tween = TweenService:Create(  --// i am creating a tween animation for the cup for it to go smoothly to the position 
			Cup.PrimaryPart,
			tweenInfo,
			{
				CFrame = CFrame.new(target.Position) * currentRotation
			}
		)

		tween:Play() --// Playing the tween animation
	end
end

local function MoveCup(Cup : Model, Number) --// moves the cup based on this shuffle's decided swap
	local currentRotation = Cup.PrimaryPart.CFrame.Rotation

	if Number == 2 then
		--// cup 2 always goes wherever ShuffleTarget says (either slot 1 or slot 3)
		local target = PositionsFolder:WaitForChild(ShuffleTarget)
		local tween = TweenService:Create(
			Cup.PrimaryPart,
			tweenInfo,
			{
				CFrame = CFrame.new(target.Position) * currentRotation
			}
		)

		Cup.Name = "Cup"..ShuffleTarget
		cupSlots[Cup] = tonumber(ShuffleTarget) --// updating its actual slot now that it moved
		tween:Play()
	elseif tostring(Number) == ShuffleTarget then
		--// this cup is the one getting swapped with, so it takes slot 2
		local target = PositionsFolder:WaitForChild("2")
		local tween = TweenService:Create(
			Cup.PrimaryPart,
			tweenInfo,
			{
				CFrame = CFrame.new(target.Position) * currentRotation
			}
		)

		Cup.Name = "Cup2"
		cupSlots[Cup] = 2 --// updating its actual slot now that it moved
		tween:Play()
	else
		--// not involved in the swap this round, stays put
		local target = PositionsFolder:WaitForChild(tostring(Number))
		local tween = TweenService:Create(
			Cup.PrimaryPart,
			tweenInfo,
			{
				CFrame = CFrame.new(target.Position) * currentRotation
			}
		)

		tween:Play()
	end
end

local function Shufflig(Cup1 : Model, Cup2 : Model, Cup3 : Model)
	--// Initiating all the cups
	InitiationCup(Cup1, 1)
	InitiationCup(Cup2, 2)
	InitiationCup(Cup3, 3)

	task.wait(1) --// waits 1 sec

	--// decide ONE time which side cup 2 is swapping with this round
	local rng = Random.new()
	ShuffleTarget = fiftyFifty(rng) and "1" or "3"

	--//Shuffling all the cups once, using each cups actual current slot instead of a hardcoded one
	MoveCup(Cup1, cupSlots[Cup1])
	MoveCup(Cup2, cupSlots[Cup2])
	MoveCup(Cup3, cupSlots[Cup3])
end

local function OpenCorrectCup(Cup : Model, OpenCup : Part) --// to show the cup that has the ball before and shuffling and to show where all cups are after
	local OldPos = Cup.PrimaryPart.CFrame --// old cframe so we can revert it

	local Tween = TweenService:Create(Cup.PrimaryPart, tweenInfo, {CFrame = OpenCup.CFrame})
	Tween:Play()
	task.wait(2)
	local Tweenreverse = TweenService:Create(Cup.PrimaryPart, tweenInfo, {CFrame = OldPos})
	Tweenreverse:Play()
end

local function StartOfRound()
	Shuffling = true
	
	local rng = Random.new()
	local CorrectCup
	local OpenCup
	local Ball

	local Cup1 = CupsFolder:WaitForChild("Cup1")
	local Cup2 = CupsFolder:WaitForChild("Cup2")
	local Cup3 = CupsFolder:WaitForChild("Cup3")

	--// resetting tracked slots at the start of every round since cups get fresh names each round
	cupSlots[Cup1] = 1
	cupSlots[Cup2] = 2
	cupSlots[Cup3] = 3

	--// we'll need the 1 in 3 function to decide which cup has the ball under it
	local NumberThatHasBall = oneInThree(rng)

	--// now we set the value to true for the cup that has the ball
	if NumberThatHasBall == 1 then
		Cup1.TheRightCup.Value = true
		Cup2.TheRightCup.Value = false
		Cup3.TheRightCup.Value = false

		CorrectCup = Cup1
		Ball = PingPongFolder:WaitForChild('Cup1')
		OpenCup = OpenedCupsFolder:WaitForChild('Cup1')
	elseif NumberThatHasBall == 2 then
		Cup1.TheRightCup.Value = false
		Cup2.TheRightCup.Value = true
		Cup3.TheRightCup.Value = false

		CorrectCup = Cup2
		Ball = PingPongFolder:WaitForChild('Cup2')
		OpenCup = OpenedCupsFolder:WaitForChild('Cup2')
	else
		Cup1.TheRightCup.Value = false
		Cup2.TheRightCup.Value = false
		Cup3.TheRightCup.Value = true

		CorrectCup = Cup3
		Ball = PingPongFolder:WaitForChild('Cup3')
		OpenCup = OpenedCupsFolder:WaitForChild('Cup3')
	end

	--//Showcase were the ball is so the player can follow it
	Ball.Transparency = 0
	OpenCorrectCup(CorrectCup, OpenCup, Ball)
	task.wait(0.55)
	Ball.Transparency = 1
	task.wait(1)

	--// Now for the Shuffling
	local RandomAmountOfShuffuling = math.random(3,6)
	
	for i = 0, RandomAmountOfShuffuling do		
		Shufflig(Cup1, Cup2, Cup3)
		task.wait(1.5) --// waiting 1.5 sec to the next shuffle 
	end
	
	Shuffling = false
end

-------------------

--// Leaderstats \\--
Players.PlayerAdded:Connect(function(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = 'leaderstats'
	leaderstats.Parent = player

	local Wins = Instance.new("IntValue")
	Wins.Name = 'Wins'
	Wins.Value = 0
	Wins.Parent = leaderstats

	--// trying to get their saved wins from before, wrapped in pcall incase the datastore is down or fails
	local success, savedWins = pcall(function()
		return winsStore:GetAsync(tostring(player.UserId))
	end)

	if success and savedWins then --// if it worked and they actually have saved data then set it
		Wins.Value = savedWins
	elseif not success then --// if it didnt work just warn it in console so we know
		warn("Failed to load data for " .. player.Name .. ": " .. tostring(savedWins))
	end
end)

--// Saving their wins when they leave the game
Players.PlayerRemoving:Connect(function(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	local Wins = leaderstats and leaderstats:FindFirstChild("Wins")

	if Wins then --// just making sure it actually exists before we try save it
		local success, err = pcall(function()
			winsStore:SetAsync(tostring(player.UserId), Wins.Value)
		end)

		if not success then
			warn("Failed to save data for " .. player.Name .. ": " .. tostring(err))
		end
	end
end)

--// Also saving on server shutdown just incase, like if server crashes or updates so nobody loses their data
game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		local leaderstats = player:FindFirstChild("leaderstats")
		local Wins = leaderstats and leaderstats:FindFirstChild("Wins")
		if Wins then
			pcall(function()
				winsStore:SetAsync(tostring(player.UserId), Wins.Value)
			end)
		end
	end
end)	
---------------------

--// Game Handler \\--

local roundInProgress = false

for _, Cup in pairs(CupsFolder:GetChildren()) do
	if Cup:IsA('Model') then
		local CupPart = Cup:WaitForChild('MainCup')
		local ClickDetec : ClickDetector = CupPart:WaitForChild('ClickDetector')
		local RightCupValue : BoolValue = Cup:WaitForChild('TheRightCup')
		
		ClickDetec.MouseClick:Connect(function(player)
			if RightCupValue.Value == true then --// If Its the right cup
				if roundInProgress and not Shuffling then --// litterly if round in progress
					roundInProgress = false -- turn it false to prevent spamming
					CorrectSound:Play() --// play the sound
					PingPongFolder:WaitForChild(Cup.Name).Transparency = 0 --// showing the ball
					OpenCorrectCup(Cup, OpenedCupsFolder:WaitForChild(Cup.Name)) --//Show the correct cup --//Green
					task.wait(0.5)
					PingPongFolder:WaitForChild(Cup.Name).Transparency = 1 --// hiding the ball

					player.leaderstats.Wins.Value += 1 --// finally giving a player a point for correct guess
					task.wait(1) --// like a mini cooldown
					GameEvent:FireClient(player) --// so i can enable the button to allow replay
				end
			else --//if it isnt
				if roundInProgress and not Shuffling then
					roundInProgress = false
					IncorrectSound:Play()
					OpenCorrectCup(Cup, OpenedCupsFolder:WaitForChild(Cup.Name)) --// it'll just open the cup he picked		
					task.wait(1)
					GameEvent:FireClient(player)	
				end
			end
		end)
	end
end

GameEvent.OnServerEvent:Connect(function(player)
	--// starting a round
	if roundInProgress then return end --// if there isnt a round in progress just a precaution
	roundInProgress = true
	StartOfRound()
end)

----------------------
