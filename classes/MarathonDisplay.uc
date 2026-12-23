//=============================================================================
// Marathon sprite display. Client-side actor that draws the MarathonFighter
// frames on a static quad, the same way DoomPawns' DPawnDisplay does.
// It faces the local camera and swaps in the current frame as its skin.
// Idle frames are chosen by the monster's facing relative to the camera:
// eight 45-degree octants, with octants 5-7 using the mirrored frames 72-83.
//=============================================================================
class MarathonDisplay extends Actor
	Transient;

var MarathonFighter Renderer;

// Height of the quad centre above the pawn's centre. The pawn's centre sits
// CollisionHeight above the floor, so this lifts the quad so its base meets the ground.
var() float FeetOffset;

simulated function Tick(float DeltaTime)
{
	local Actor ViewActor;
	local vector CamLoc;
	local rotator CamRot, FaceRot;
	local PlayerController PC;
	local Texture Frame;
	local int Relative, Octant, Index;

	if (Renderer == None)
	{
		Destroy();
		return;
	}

	Relative = 0;
	PC = Level.GetLocalPlayerController();
	if (PC != None)
	{
		PC.PlayerCalcView(ViewActor, CamLoc, CamRot);
		FaceRot = rotator(CamLoc - Renderer.Location);
		// Angle of the monster's facing away from the camera direction, 0 = facing the camera.
		Relative = (Renderer.Rotation.Yaw - FaceRot.Yaw) & 65535;
		FaceRot.Pitch = 0;
		FaceRot.Roll = 0;
		SetRotation(FaceRot);
	}
	SetLocation(Renderer.Location + vect(0,0,1) * FeetOffset);

	Octant = ((Relative + 4096) >> 13) & 7;
	if (Renderer.AnimFrame < 4)
	{
		// Idle walk step within the facing group.
		if (Octant <= 4)
			Index = Octant * 4 + Renderer.AnimFrame;
		else
			Index = 72 + (7 - Octant) * 4 + Renderer.AnimFrame;
	}
	else
		Index = Renderer.AnimFrame;

	Frame = Renderer.GetFrame(Index);
	if (Frame != None)
		Skins[0] = Frame;
}

defaultproperties
{
	DrawType=DT_StaticMesh
	StaticMesh=StaticMesh'DoomPawns2k4.NormalMesh'
	Style=STY_Masked
	bUnlit=True
	bAlwaysTick=True
	RemoteRole=ROLE_None
	bOwnerNoSee=False
	FeetOffset=76
}
