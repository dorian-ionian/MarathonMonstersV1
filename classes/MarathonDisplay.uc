//=============================================================================
// Marathon sprite display. Client-side actor that draws the MarathonFighter
// frames on a static quad, the same way DoomPawns' DPawnDisplay does.
// It faces the local camera and swaps in the current frame as its skin.
//=============================================================================
class MarathonDisplay extends Actor
	Transient;

var MarathonFighter Renderer;

simulated function Tick(float DeltaTime)
{
	local Actor ViewActor;
	local vector CamLoc;
	local rotator CamRot, FaceRot;
	local PlayerController PC;
	local Texture Frame;

	if (Renderer == None)
	{
		Destroy();
		return;
	}
	SetLocation(Renderer.Location);

	PC = Level.GetLocalPlayerController();
	if (PC != None)
	{
		PC.PlayerCalcView(ViewActor, CamLoc, CamRot);
		FaceRot = rotator(CamLoc - Location);
		FaceRot.Pitch = 0;
		FaceRot.Roll = 0;
		SetRotation(FaceRot);
	}

	Frame = Renderer.GetFrame(Renderer.AnimFrame);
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
}
