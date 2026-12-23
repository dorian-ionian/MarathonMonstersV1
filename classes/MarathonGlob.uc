class MarathonGlob extends Projectile;

// Ranged staff glob fired by MarathonFighter. Uses the small glob frames 59-62 as a camera-facing sprite.
// The sprite cycles on every client, since the texture is not replicated.

var Texture GlobFrames[4];
var int GlobFrame;
var float GlobFrameTime;

simulated function PostBeginPlay()
{
	Super.PostBeginPlay();
	Velocity = Speed * Vector(Rotation);
	Texture = GlobFrames[0];
}

simulated event Tick(float DeltaTime)
{
	GlobFrameTime += DeltaTime;
	if (GlobFrameTime >= 0.08)
	{
		GlobFrameTime = 0;
		GlobFrame = (GlobFrame + 1) % ArrayCount(GlobFrames);
		Texture = GlobFrames[GlobFrame];
	}
}

simulated function ProcessTouch(Actor Other, Vector HitLocation)
{
	if (Other == None || Other == Instigator || Other.IsA('MarathonFighter'))
		return;
	if (Role == ROLE_Authority)
		Other.TakeDamage(Damage, Instigator, HitLocation, MomentumTransfer * Normal(Velocity), MyDamageType);
	Explode(HitLocation, Normal(HitLocation - Other.Location));
}

simulated function Explode(vector HitLocation, vector HitNormal)
{
	Destroy();
}

defaultproperties
{
	Speed=700
	MaxSpeed=900
	Damage=12
	DamageRadius=0
	MomentumTransfer=2000
	MyDamageType=Class'Engine.DamageType'
	LifeSpan=4
	bUnlit=true
	bDynamicLight=false
	DrawType=DT_Sprite
	Style=STY_Alpha
	DrawScale=0.5
	GlobFrames(0)=Texture'MarathonMonstersV1.Marathon.MF059'
	GlobFrames(1)=Texture'MarathonMonstersV1.Marathon.MF060'
	GlobFrames(2)=Texture'MarathonMonstersV1.Marathon.MF061'
	GlobFrames(3)=Texture'MarathonMonstersV1.Marathon.MF062'
}
