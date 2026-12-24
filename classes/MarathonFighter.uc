class MarathonFighter extends DoomPawns;

// Sprite-based ground monster built from the Marathon 09_fighter frames.
// Extends DoomPawns: the framework's DoomController drives attacks through PlayMyAnim,
// and TimedReply lands the hit. The MarathonDisplay (RenderingClass) draws the frames.
// The server picks the animation range and advances AnimFrame in Tick.
// Clients only display the replicated AnimFrame.
// AnimFrame is a step within the current set. GetFrameIndex maps set + step + facing to a frame.
// Walk: frames 0-19 are five facings of four steps; facings past the side use frames 72-83 (mirrors of 4-15).
// Idle: the stock stationary pose per facing (24, 28, 53, 88, 54, 32, 97, 96), held still.
// Attack: 24-27 front, 28-31 front-other, 32/34/35 profile (84-87 and mirrors 88-91).
// Pain: one standing hit pose per facing (49 side, 50 mirror side, 53 arm-up, 54 front).
// Death: gore burst 20-23, then 41-44 side, 45-48 front, mirrors of 41-44 at 92-95.
// Frames 36-40 and 51-59 are gore/death or blood effects and are not used. Frame 33 is blank, so the profile attack uses 32, 34, 35, 35.

const SET_Idle = 0;
const SET_Attack = 1;
const SET_Pain = 2;
const SET_Death = 3;
const SET_Walk = 4;
const SET_Gib = 5;

var Texture Frames[98];
var int AnimFrame;

var int AnimSet;
var int AnimFirst, AnimLast;
var float FrameDelay, FrameAccum;
var bool bLoopAnim, bHoldLast;
var bool bMelee;
var float ChatterTime;

replication
{
	unreliable if (Role == ROLE_Authority)
		AnimFrame, AnimSet;
}

simulated function PostBeginPlay()
{
	Super.PostBeginPlay();
	// The visible body is the Render display quad (MarathonDisplay), so the pawn's own draw is hidden.
	SetDrawType(DT_None);
	if (Role == ROLE_Authority)
	{
		PlaySound(sound'MarathonMonstersV1.MarathonSounds.MFActivate', SLOT_Talk);
		SetFrameRange(0, 0, 1, true, SET_Idle, false);
		ChatterTime = 3 + FRand() * 4;
	}
}

// Frame texture for the display actor. Frames is too large to index from another class.
simulated function Texture GetFrame(int Index)
{
	if (Index < 0 || Index >= ArrayCount(Frames))
		return None;
	return Frames[Index];
}

// Frame index for the current set and step, given the viewing octant (0 = monster faces the camera).
simulated function int GetFrameIndex(int Octant)
{
	local int FrameBase;

	if (AnimSet == SET_Walk)
	{
		if (Octant <= 4)
			FrameBase = Octant * 4;
		else
			FrameBase = 72 + (7 - Octant) * 4;
		return FrameBase + AnimFrame;
	}
	if (AnimSet == SET_Attack)
	{
		if (Octant == 0 || Octant == 4)
			FrameBase = 24;
		else if (Octant == 1 || Octant == 7)
			FrameBase = 28;
		else if (Octant == 2 || Octant == 3)
			FrameBase = 88;
		else
			FrameBase = 84;
		return FrameBase + AnimFrame;
	}
	if (AnimSet == SET_Death)
	{
		if (Octant == 2 || Octant == 3)
			FrameBase = 41;
		else if (Octant == 5 || Octant == 6)
			FrameBase = 92;
		else
			FrameBase = 45;
		return FrameBase + AnimFrame;
	}
	// Idle: the stock "stationary" pose for each of the eight views, from the 09_fighter shapes.
	// 88 = mirror of 32 and 96/97 = mirrors of 28 and 53 (added for the far side).
	if (AnimSet == SET_Idle)
	{
		if (Octant == 0) return 24;
		if (Octant == 1) return 28;
		if (Octant == 2) return 53;
		if (Octant == 3) return 88;
		if (Octant == 4) return 54;
		if (Octant == 5) return 32;
		if (Octant == 6) return 97;
		return 96;
	}
	// Pain: one standing hit pose per facing.
	if (AnimSet == SET_Pain)
	{
		if (Octant == 0 || Octant == 4)
			return 54;
		else if (Octant == 1 || Octant == 7)
			return 53;
		else if (Octant == 2 || Octant == 3)
			return 49;
		return 50;
	}
	if (AnimSet == SET_Gib)
		return 20 + AnimFrame;
	return 0;
}

// Standing still plays the idle frames. Moving plays the walk steps.
function UpdateStance()
{
	if (AnimSet != SET_Idle && AnimSet != SET_Walk)
		return;
	if (VSize(Velocity) > 20)
	{
		if (AnimSet != SET_Walk)
			SetFrameRange(0, 3, 10, true, SET_Walk, false);
	}
	else if (AnimSet != SET_Idle)
		SetFrameRange(0, 0, 1, true, SET_Idle, false);
}

simulated event Tick(float DeltaTime)
{
	Super.Tick(DeltaTime);
	if (Role == ROLE_Authority)
	{
		UpdateStance();
		AdvanceFrames(DeltaTime);
		if ((AnimSet == SET_Idle || AnimSet == SET_Walk) && Health > 0)
		{
			ChatterTime -= DeltaTime;
			if (ChatterTime <= 0)
			{
				PlaySound(sound'MarathonMonstersV1.MarathonSounds.MFChatter', SLOT_Talk);
				ChatterTime = 4 + FRand() * 4;
			}
		}
	}
}

function SetFrameRange(int First, int Last, float Rate, bool bLoop, int NewSet, bool bHold)
{
	AnimSet = NewSet;
	AnimFirst = First;
	AnimLast = Last;
	FrameDelay = 1.0 / Rate;
	FrameAccum = 0;
	bLoopAnim = bLoop;
	bHoldLast = bHold;
	AnimFrame = First;
}

function AdvanceFrames(float DeltaTime)
{
	FrameAccum += DeltaTime;
	if (FrameAccum < FrameDelay)
		return;
	FrameAccum = 0;
	if (AnimFrame < AnimLast)
		AnimFrame++;
	else if (bLoopAnim)
		AnimFrame = AnimFirst;
	else if (AnimSet == SET_Gib)
		SetFrameRange(0, 3, 6, false, SET_Death, true);
	else if (!bHoldLast)
		SetFrameRange(0, 0, 1, true, SET_Idle, false);
}

// DoomController calls PlayMyAnim('Melee' or 'Fire') and sleeps for the returned length.
// Walk and still are handled by UpdateStance from Tick, so they only return.
function float PlayMyAnim(name MyAnimName)
{
	if (MyAnimName == 'Walk' || MyAnimName == 'Fall')
	{
		AnimChange = 0;
		return 0;
	}
	if (MyAnimName == 'Still')
	{
		AnimChange = 1;
		return 0;
	}

	bMelee = (MyAnimName == 'Melee');
	AnimChange = 2;
	SetFrameRange(0, 3, 8, false, SET_Attack, false);
	PlaySound(sound'MarathonMonstersV1.MarathonSounds.MFWail', SLOT_Talk);
	// The hit lands on the third attack frame.
	CallTimer(0.25, false);
	return 0.5;
}

// Runs from the display timer at the attack hit point.
function TimedReply()
{
	if (Controller == None)
		return;
	Controller.Target = Controller.Enemy;
	if (bMelee)
	{
		if (MeleeDamageTarget(GetFromRange(DeMeleeDamage), vect(0,0,0)))
			PlaySound(sound'MarathonMonstersV1.MarathonSounds.MFSwing', SLOT_Misc);
		else
			PlaySound(sound'MarathonMonstersV1.MarathonSounds.MFFlyby', SLOT_Misc);
	}
	else
		FireProj(vect(1,0,0));
}

function PlayTakeHit(vector HitLocation, int Damage, class<DamageType> DamageType)
{
	Super.PlayTakeHit(HitLocation, Damage, DamageType);
	if (Role == ROLE_Authority && AnimSet != SET_Attack && AnimSet != SET_Death && AnimSet != SET_Gib)
		SetFrameRange(0, 0, 4, false, SET_Pain, false);
}

// The gore burst plays first, then the death frames hold on the last step until the display's LifeSpan (DeathSpeed) runs out.
event PlayDying(class<DamageType> DamageType, vector HitLoc)
{
	if (Role == ROLE_Authority)
		SetFrameRange(0, 3, 10, false, SET_Gib, false);
	Super.PlayDying(DamageType, HitLoc);
}

defaultproperties
{
	RenderingClass=Class'MarathonMonstersV1.MarathonDisplay'
	bCarcassMe=False
	Health=150
	MeleeRange=60
	DeMeleeDamage=(Min=12,Max=12)
	bHasMelee=True
	bHasRangedAttack=True
	RangedProjectile=Class'MarathonMonstersV1.MarathonGlob'
	PauseAfterShooting=2.5
	GroundSpeed=260
	CollisionRadius=28
	CollisionHeight=44
	DrawScale=1.0
	FrameDelay=0.1
	HitSound1=Sound'MarathonMonstersV1.MarathonSounds.MFHit'
	HitSound2=Sound'MarathonMonstersV1.MarathonSounds.MFHit'
	Die=Sound'MarathonMonstersV1.MarathonSounds.MFScream'
	Die2=Sound'MarathonMonstersV1.MarathonSounds.MFScream'
	Frames(0)=Texture'MarathonMonstersV1.Marathon.MF000'
	Frames(1)=Texture'MarathonMonstersV1.Marathon.MF001'
	Frames(2)=Texture'MarathonMonstersV1.Marathon.MF002'
	Frames(3)=Texture'MarathonMonstersV1.Marathon.MF003'
	Frames(4)=Texture'MarathonMonstersV1.Marathon.MF004'
	Frames(5)=Texture'MarathonMonstersV1.Marathon.MF005'
	Frames(6)=Texture'MarathonMonstersV1.Marathon.MF006'
	Frames(7)=Texture'MarathonMonstersV1.Marathon.MF007'
	Frames(8)=Texture'MarathonMonstersV1.Marathon.MF008'
	Frames(9)=Texture'MarathonMonstersV1.Marathon.MF009'
	Frames(10)=Texture'MarathonMonstersV1.Marathon.MF010'
	Frames(11)=Texture'MarathonMonstersV1.Marathon.MF011'
	Frames(12)=Texture'MarathonMonstersV1.Marathon.MF012'
	Frames(13)=Texture'MarathonMonstersV1.Marathon.MF013'
	Frames(14)=Texture'MarathonMonstersV1.Marathon.MF014'
	Frames(15)=Texture'MarathonMonstersV1.Marathon.MF015'
	Frames(16)=Texture'MarathonMonstersV1.Marathon.MF016'
	Frames(17)=Texture'MarathonMonstersV1.Marathon.MF017'
	Frames(18)=Texture'MarathonMonstersV1.Marathon.MF018'
	Frames(19)=Texture'MarathonMonstersV1.Marathon.MF019'
	Frames(20)=Texture'MarathonMonstersV1.Marathon.MF020'
	Frames(21)=Texture'MarathonMonstersV1.Marathon.MF021'
	Frames(22)=Texture'MarathonMonstersV1.Marathon.MF022'
	Frames(23)=Texture'MarathonMonstersV1.Marathon.MF023'
	Frames(24)=Texture'MarathonMonstersV1.Marathon.MF024'
	Frames(25)=Texture'MarathonMonstersV1.Marathon.MF025'
	Frames(26)=Texture'MarathonMonstersV1.Marathon.MF026'
	Frames(27)=Texture'MarathonMonstersV1.Marathon.MF027'
	Frames(28)=Texture'MarathonMonstersV1.Marathon.MF028'
	Frames(29)=Texture'MarathonMonstersV1.Marathon.MF029'
	Frames(30)=Texture'MarathonMonstersV1.Marathon.MF030'
	Frames(31)=Texture'MarathonMonstersV1.Marathon.MF031'
	Frames(32)=Texture'MarathonMonstersV1.Marathon.MF032'
	Frames(33)=Texture'MarathonMonstersV1.Marathon.MF033'
	Frames(34)=Texture'MarathonMonstersV1.Marathon.MF034'
	Frames(35)=Texture'MarathonMonstersV1.Marathon.MF035'
	Frames(36)=Texture'MarathonMonstersV1.Marathon.MF036'
	Frames(37)=Texture'MarathonMonstersV1.Marathon.MF037'
	Frames(38)=Texture'MarathonMonstersV1.Marathon.MF038'
	Frames(39)=Texture'MarathonMonstersV1.Marathon.MF039'
	Frames(40)=Texture'MarathonMonstersV1.Marathon.MF040'
	Frames(41)=Texture'MarathonMonstersV1.Marathon.MF041'
	Frames(42)=Texture'MarathonMonstersV1.Marathon.MF042'
	Frames(43)=Texture'MarathonMonstersV1.Marathon.MF043'
	Frames(44)=Texture'MarathonMonstersV1.Marathon.MF044'
	Frames(45)=Texture'MarathonMonstersV1.Marathon.MF045'
	Frames(46)=Texture'MarathonMonstersV1.Marathon.MF046'
	Frames(47)=Texture'MarathonMonstersV1.Marathon.MF047'
	Frames(48)=Texture'MarathonMonstersV1.Marathon.MF048'
	Frames(49)=Texture'MarathonMonstersV1.Marathon.MF049'
	Frames(50)=Texture'MarathonMonstersV1.Marathon.MF050'
	Frames(51)=Texture'MarathonMonstersV1.Marathon.MF051'
	Frames(52)=Texture'MarathonMonstersV1.Marathon.MF052'
	Frames(53)=Texture'MarathonMonstersV1.Marathon.MF053'
	Frames(54)=Texture'MarathonMonstersV1.Marathon.MF054'
	Frames(55)=Texture'MarathonMonstersV1.Marathon.MF055'
	Frames(56)=Texture'MarathonMonstersV1.Marathon.MF056'
	Frames(57)=Texture'MarathonMonstersV1.Marathon.MF057'
	Frames(58)=Texture'MarathonMonstersV1.Marathon.MF058'
	Frames(59)=Texture'MarathonMonstersV1.Marathon.MF059'
	Frames(60)=Texture'MarathonMonstersV1.Marathon.MF060'
	Frames(61)=Texture'MarathonMonstersV1.Marathon.MF061'
	Frames(62)=Texture'MarathonMonstersV1.Marathon.MF062'
	Frames(63)=Texture'MarathonMonstersV1.Marathon.MF063'
	Frames(64)=Texture'MarathonMonstersV1.Marathon.MF064'
	Frames(65)=Texture'MarathonMonstersV1.Marathon.MF065'
	Frames(66)=Texture'MarathonMonstersV1.Marathon.MF066'
	Frames(67)=Texture'MarathonMonstersV1.Marathon.MF067'
	Frames(68)=Texture'MarathonMonstersV1.Marathon.MF068'
	Frames(69)=Texture'MarathonMonstersV1.Marathon.MF069'
	Frames(70)=Texture'MarathonMonstersV1.Marathon.MF070'
	Frames(71)=Texture'MarathonMonstersV1.Marathon.MF071'
	Frames(72)=Texture'MarathonMonstersV1.Marathon.MF072'
	Frames(73)=Texture'MarathonMonstersV1.Marathon.MF073'
	Frames(74)=Texture'MarathonMonstersV1.Marathon.MF074'
	Frames(75)=Texture'MarathonMonstersV1.Marathon.MF075'
	Frames(76)=Texture'MarathonMonstersV1.Marathon.MF076'
	Frames(77)=Texture'MarathonMonstersV1.Marathon.MF077'
	Frames(78)=Texture'MarathonMonstersV1.Marathon.MF078'
	Frames(79)=Texture'MarathonMonstersV1.Marathon.MF079'
	Frames(80)=Texture'MarathonMonstersV1.Marathon.MF080'
	Frames(81)=Texture'MarathonMonstersV1.Marathon.MF081'
	Frames(82)=Texture'MarathonMonstersV1.Marathon.MF082'
	Frames(83)=Texture'MarathonMonstersV1.Marathon.MF083'
	Frames(84)=Texture'MarathonMonstersV1.Marathon.MF032'
	Frames(85)=Texture'MarathonMonstersV1.Marathon.MF034'
	Frames(86)=Texture'MarathonMonstersV1.Marathon.MF035'
	Frames(87)=Texture'MarathonMonstersV1.Marathon.MF035'
	Frames(88)=Texture'MarathonMonstersV1.Marathon.MF088'
	Frames(89)=Texture'MarathonMonstersV1.Marathon.MF089'
	Frames(90)=Texture'MarathonMonstersV1.Marathon.MF090'
	Frames(91)=Texture'MarathonMonstersV1.Marathon.MF091'
	Frames(92)=Texture'MarathonMonstersV1.Marathon.MF092'
	Frames(93)=Texture'MarathonMonstersV1.Marathon.MF093'
	Frames(94)=Texture'MarathonMonstersV1.Marathon.MF094'
	Frames(95)=Texture'MarathonMonstersV1.Marathon.MF095'
	Frames(96)=Texture'MarathonMonstersV1.Marathon.MF096'
	Frames(97)=Texture'MarathonMonstersV1.Marathon.MF097'
}
