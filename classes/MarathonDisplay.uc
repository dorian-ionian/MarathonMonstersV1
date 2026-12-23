//=============================================================================
// Marathon sprite display. Client-side actor that draws the MarathonFighter
// frames on a static quad, the same way DoomPawns' DPawnDisplay does.
// It faces the local camera and swaps in the current frame as its skin.
// The frame is chosen by the current animation set and the monster's facing
// relative to the camera (eight 45-degree octants), see MarathonFighter.GetFrameIndex.
//=============================================================================
class MarathonDisplay extends DPawnDisplay
	Transient;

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
	local MarathonFighter M;

	M = MarathonFighter(Renderer);
	if (M == None)
	{
		Destroy();
		return;
	}
	if (Level.NetMode == NM_DedicatedServer)
	{
		Disable('Tick');
		return;
	}
	// Clients run the death state here, as DPawnDisplay does, so this quad lives DeathSpeed seconds.
	if (M.bDidDied && !bHasDied)
	{
		bHasDied = True;
		if (Level.NetMode == NM_Client)
			M.GoToState('Dying');
	}
	// DPawnDisplay.Initialized copies the pawn's bUnlit, which is False for DoomPawns, so set it here.
	bUnlit = True;

	Relative = 0;
	PC = Level.GetLocalPlayerController();
	if (PC != None)
	{
		PC.PlayerCalcView(ViewActor, CamLoc, CamRot);
		FaceRot = rotator(CamLoc - M.Location);
		// Angle of the monster's facing away from the camera direction, 0 = facing the camera.
		Relative = (M.Rotation.Yaw - FaceRot.Yaw) & 65535;
		FaceRot.Pitch = 0;
		FaceRot.Roll = 0;
		SetRotation(FaceRot);
	}
	SetLocation(M.Location + vect(0,0,1) * FeetOffset);

	Octant = ((Relative + 4096) >> 13) & 7;
	Index = M.GetFrameIndex(Octant);

	Frame = M.GetFrame(Index);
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
	Physics=PHYS_None
	bTrailerAllowRotation=False
	FeetOffset=76
}
