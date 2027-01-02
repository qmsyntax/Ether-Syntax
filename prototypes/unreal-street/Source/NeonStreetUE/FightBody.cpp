// The bodies: blending the movement clips, and the people who wear them.
#include "Fight.h"
#include "Animation/AnimInstanceProxy.h"
#include "Animation/AnimNodeBase.h"
#include "Animation/AnimSequence.h"
#include "AnimationRuntime.h"
#include "TwoBoneIK.h"
#include "Components/CapsuleComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/StaticMesh.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "PhysicsEngine/PhysicsAsset.h"

static const TCHAR* Root = TEXT("/Game/Characters/Mannequins/Anims/");
static UAnimSequence* Seq(const FString& P) { FString N = FPaths::GetBaseFilename(P); auto* S = LoadObject<UAnimSequence>(nullptr, *(Root + P + "." + N)); if (!S) UE_LOG(LogTemp, Error, TEXT("NEON no clip %s"), *P); return S; }
void FGait::Load(const TCHAR* Dir, const TCHAR* IdleName, const TCHAR* Pre)
{
	const TCHAR* Ds[] = { TEXT("Fwd"), TEXT("Fwd_Right"), TEXT("Right"), TEXT("Bwd_Right"), TEXT("Bwd"), TEXT("Bwd_Left"), TEXT("Left"), TEXT("Fwd_Left") }; Idle = Seq(FString(Dir) + "/" + IdleName);
	for (auto* D : Ds) { Walk.Add(Seq(FString::Printf(TEXT("%s/Walk/%s_Walk_%s"), Dir, Pre, D))); Jog.Add(Seq(FString::Printf(TEXT("%s/Jog/%s_Jog_%s"), Dir, Pre, D))); }
	auto V = [](UAnimSequence* S, float D) { if (!S) return D; float L = S->ExtractRootMotionFromRange(0, S->GetPlayLength(), FAnimExtractContext(0.0, true)).GetTranslation().Size2D() / S->GetPlayLength(); return L > 20 ? L : D; }; WalkV = V(Walk[0], 150); JogV = V(Jog[0], 400); UE_LOG(LogTemp, Display, TEXT("NEON gait %s walks %.0f jogs %.0f cm/s"), Dir, WalkV, JogV);
}

struct FFightProxy : public FAnimInstanceProxy
{
	FAsk A; FPoseSnapshot Snap; TArray<TPair<FName, FTransform>> Led; const UAnimSequence* Face = nullptr; float FaceT = 0; bool bLed = false;
	FFightProxy(UAnimInstance* I) : FAnimInstanceProxy(I) {}
	virtual void PreUpdate(UAnimInstance* I, float Dt) override
	{
		FAnimInstanceProxy::PreUpdate(I, Dt); auto* F = CastChecked<UFightAnim>(I); A = F->Ask; if (A.SnapW > 0) Snap = F->Snap; bLed = F->Follow != nullptr; Face = F->Face; FaceT += Dt;
		if (bLed) { Led.Reset(); auto* M = F->Follow->GetSkeletalMeshAsset(); if (M) { const auto& Rs = M->GetRefSkeleton(); const TArray<FTransform>& L = F->Follow->GetBoneSpaceTransforms(); for (int32 K = 0; K < L.Num() && K < Rs.GetNum(); K++) Led.Add({ Rs.GetBoneName(K), L[K] }); } }
	}
	static void Take(const UAnimSequence* S, float T, FPoseContext& O, bool bLoop) { FAnimationPoseData D(O); S->GetAnimationPose(D, FAnimExtractContext((double)FMath::Clamp(T, 0.f, S->GetPlayLength() - .001f), true, {}, bLoop)); }
	static void Mix(FPoseContext& O, FPoseContext& B, float W) { if (W <= .001f) return; FPoseContext Was(O); Was = O; FAnimationPoseData D(O), X(Was), Y(B); FAnimationRuntime::BlendTwoPosesTogether(X, Y, 1 - W, D); }
	void Hold(FPoseContext& O, const FBoneContainer& B, float W)
	{
		const FReferenceSkeleton& Rs = B.GetReferenceSkeleton(); auto Ix = [&](const TCHAR* N) { int32 I = Rs.FindBoneIndex(N); return I == INDEX_NONE ? FCompactPoseBoneIndex(INDEX_NONE) : B.MakeCompactPoseIndex(FMeshPoseBoneIndex(I)); }; auto Cs = [&](FCompactPoseBoneIndex C) { FTransform X = O.Pose[C]; for (C = B.GetParentBoneIndex(C); C != INDEX_NONE; C = B.GetParentBoneIndex(C)) X *= O.Pose[C]; return X; };
		FCompactPoseBoneIndex U = Ix(TEXT("upperarm_l")), L = Ix(TEXT("lowerarm_l")), H = Ix(TEXT("hand_l")), Ri = Ix(TEXT("hand_r")); if (W < .01f || U == INDEX_NONE || L == INDEX_NONE || H == INDEX_NONE || Ri == INDEX_NONE) return; FTransform Up = Cs(B.GetParentBoneIndex(U)), a = O.Pose[U] * Up, b = O.Pose[L] * a, c = O.Pose[H] * b, T = A.Grip * Cs(Ri); T.AddToTranslation(A.Reach); T.Blend(c, T, W);
		AnimationCore::SolveTwoBoneIK(a, b, c, b.GetLocation(), T.GetLocation(), false, 1, 1); c.SetRotation(T.GetRotation()); O.Pose[U].SetRotation(a.GetRelativeTransform(Up).GetRotation()); O.Pose[L].SetRotation(b.GetRelativeTransform(a).GetRotation()); O.Pose[H].SetRotation(c.GetRelativeTransform(b).GetRotation());
	}
	virtual bool Evaluate(FPoseContext& O) override
	{
		if (bLed)   // a face: keeps its own expression, and takes neck and head from the body it sits on
		{
			if (Face) Take(Face, FMath::Fmod(FaceT, Face->GetPlayLength()), O, true); else O.ResetToRefPose(); const FBoneContainer& B = O.Pose.GetBoneContainer(); const FReferenceSkeleton& Rs = B.GetReferenceSkeleton();
			for (auto& L : Led) { int32 I = Rs.FindBoneIndex(L.Key); if (I == INDEX_NONE) continue; FCompactPoseBoneIndex C = B.MakeCompactPoseIndex(FMeshPoseBoneIndex(I)); if (C != INDEX_NONE) O.Pose[C] = L.Value; } return true;
		}
		if (!A.G || !A.G->Idle) { O.ResetToRefPose(); return true; }
		Take(A.G->Idle, FMath::Fmod(A.IdleT, A.G->Idle->GetPlayLength()), O, true); const FBoneContainer& B = O.Pose.GetBoneContainer(); const float V = A.Vel.Size();
		if (V > 8)
		{
			float An = FMath::Atan2(A.Vel.Y, A.Vel.X) / (PI / 4); if (An < 0) An += 8; int32 I = (int32)An % 8, J = (I + 1) % 8; float W = An - FMath::FloorToFloat(An); FPoseContext M(O); bool bAny = false;
			auto Set = [&](const TArray<UAnimSequence*>& C, FPoseContext& Q) { if (!C[I] || !C[J]) return false; Take(C[I], A.Phase * C[I]->GetPlayLength(), Q, true); if (W > .02f) { FPoseContext N(O); Take(C[J], A.Phase * C[J]->GetPlayLength(), N, true); Mix(Q, N, W); } return true; };
			float Run = FMath::Clamp((V - A.G->WalkV) / FMath::Max(40.f, A.G->JogV - A.G->WalkV), 0.f, 1.f); bAny = Set(Run > .5f ? A.G->Jog : A.G->Walk, M); if (bAny && Run > .02f && Run < .98f) { FPoseContext M2(O); if (Set(Run > .5f ? A.G->Walk : A.G->Jog, M2)) Mix(M, M2, Run > .5f ? 1 - Run : Run); } if (bAny) Mix(O, M, FMath::Clamp(V / 90, 0.f, 1.f));
		}
		if (A.Shot && A.ShotW > .001f)
		{
			FPoseContext S(O); Take(A.Shot, A.ShotT, S, false); if (!A.bUpper) Mix(O, S, A.ShotW);
			else { const FReferenceSkeleton& Rs = B.GetReferenceSkeleton(); int32 Sp = Rs.FindBoneIndex("spine_02"); for (FCompactPoseBoneIndex C : O.Pose.ForEachBoneIndex()) { int32 K = B.MakeMeshPoseIndex(C).GetInt(); if (K == Sp || Rs.BoneIsChildOf(K, Sp)) { FTransform X; X.Blend(O.Pose[C], S.Pose[C], A.ShotW); O.Pose[C] = X; } } }
		}
		if (A.Extra && A.ExtraW > .001f) { FPoseContext S(O, true); Take(A.Extra, A.ExtraT, S, false); FAnimationPoseData D(O), X(S); FAnimationRuntime::AccumulateAdditivePose(D, X, A.ExtraW, A.Extra->GetAdditiveAnimType()); O.Pose.NormalizeRotations(); }
		if (FMath::Abs(A.Pitch) + FMath::Abs(A.Yaw) > .1f)
		{
			const FReferenceSkeleton& Rs = B.GetReferenceSkeleton(); const FName Sp[] = { "spine_01", "spine_02", "spine_03", "spine_04", "spine_05" }; FQuat Qt = FQuat(FVector(1, 0, 0), FMath::DegreesToRadians(A.Pitch / 5)) * FQuat(FVector(0, 0, 1), FMath::DegreesToRadians(A.Yaw / 5)); TArray<TPair<FCompactPoseBoneIndex, FQuat>, TInlineAllocator<5>> Do;
			for (FName N : Sp) { int32 K = Rs.FindBoneIndex(N); if (K == INDEX_NONE) continue; FCompactPoseBoneIndex C = B.MakeCompactPoseIndex(FMeshPoseBoneIndex(K)); if (C == INDEX_NONE) continue; FQuat Pa = FQuat::Identity; for (FCompactPoseBoneIndex Q = B.GetParentBoneIndex(C); Q != INDEX_NONE; Q = B.GetParentBoneIndex(Q)) Pa = O.Pose[Q].GetRotation() * Pa; Do.Add({ C, Pa.Inverse() * Qt * Pa }); }
			for (auto& D : Do) O.Pose[D.Key].SetRotation((D.Value * O.Pose[D.Key].GetRotation()).GetNormalized());
		}
		if (A.bGrip && !A.Extra)   // a body of other proportions: bring the left hand back onto the gun
			Hold(O, B, 1 - (A.Shot ? A.ShotW : 0)); else if (A.bGrip) Hold(O, B, 1);
		if (A.SnapW > .001f && Snap.bIsValid) { const FReferenceSkeleton& Rs = B.GetReferenceSkeleton(); for (int32 K = 0; K < Snap.BoneNames.Num(); K++) { int32 I = Rs.FindBoneIndex(Snap.BoneNames[K]); if (I == INDEX_NONE) continue; FCompactPoseBoneIndex C = B.MakeCompactPoseIndex(FMeshPoseBoneIndex(I)); if (C == INDEX_NONE) continue; FTransform X; X.Blend(O.Pose[C], Snap.LocalTransforms[K], A.SnapW); O.Pose[C] = X; } }
		return true;
	}
};
FAnimInstanceProxy* UFightAnim::CreateAnimInstanceProxy() { return new FFightProxy(this); }
void UFightAnim::Move(const FGait& G, FVector2f Want, float Pitch, float Dt)
{
	Ask.G = &G; Ask.Vel = FMath::Lerp(Ask.Vel, Want, 1 - FMath::Exp(-Dt * 11)); Ask.Pitch = Pitch; Ask.IdleT += Dt; const float V = Ask.Vel.Size(), Run = FMath::Clamp((V - G.WalkV) / FMath::Max(40.f, G.JogV - G.WalkV), 0.f, 1.f); auto* C = Run > .5f ? (G.Jog.Num() ? G.Jog[0] : nullptr) : (G.Walk.Num() ? G.Walk[0] : nullptr);
	if (C) Ask.Phase = FMath::Frac(Ask.Phase + Dt / C->GetPlayLength() * FMath::Clamp(V / (Run > .5f ? G.JogV : G.WalkV), .6f, 1.7f));
	if (Ask.Shot) { Ask.ShotT += Dt * Rate; float L = (Ask.Shot->GetPlayLength() - Ask.ShotT) / FMath::Max(.1f, Rate); bool bEnd = L < Out; Ask.ShotW = FMath::FInterpConstantTo(Ask.ShotW, bEnd ? 0.f : 1.f, Dt, bEnd ? 1 / FMath::Max(.01f, Out) : 9); if (bEnd && Ask.ShotW <= 0) Ask.Shot = nullptr; }
	if (Ask.Extra) { Ask.ExtraT += Dt; if (Ask.ExtraT >= Ask.Extra->GetPlayLength()) Ask.Extra = nullptr; } if (Ask.SnapW > 0) Ask.SnapW = FMath::Max(0.f, Ask.SnapW - Dt / .75f);
}
void UFightAnim::Play(UAnimSequence* S, float From, float R, bool bUp, float O) { if (!S) return; ShotKeep = S; Ask.Shot = S; Ask.ShotT = From; Ask.ShotW = .01f; Ask.bUpper = bUp; Rate = R; Out = O; }
void UFightAnim::Nudge(UAnimSequence* S, float W) { if (!S) return; ExtraKeep = S; Ask.Extra = S; Ask.ExtraT = 0; Ask.ExtraW = W; }

// --- people ------------------------------------------------------------------------------------------------------------
AFighter::AFighter()
{
	PrimaryActorTick.bCanEverTick = false; AutoPossessAI = EAutoPossessAI::Disabled; GetCapsuleComponent()->InitCapsuleSize(34, 92); GetCapsuleComponent()->SetCollisionResponseToChannel(ECC_Visibility, ECR_Ignore); GetCapsuleComponent()->SetCollisionResponseToChannel(ECC_Camera, ECR_Ignore);
	auto* M = GetCharacterMovement(); M->bRunPhysicsWithNoController = true; M->MaxWalkSpeed = 420; M->MaxAcceleration = 3200; M->BrakingDecelerationWalking = 2600; M->GroundFriction = 9; M->bOrientRotationToMovement = false; M->SetWalkableFloorAngle(50); bUseControllerRotationYaw = false; GetMesh()->SetRelativeLocationAndRotation(FVector(0, 0, -92), FRotator(0, -90, 0));
}
UStaticMeshComponent* AFighter::Part(const TCHAR* Bone, const TCHAR* N, FVector At, FVector Size, FRotator Turn, UMaterialInterface* M)
{
	auto* C = NewObject<UStaticMeshComponent>(this); C->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, *FString::Printf(TEXT("/Engine/BasicShapes/%s.%s"), N, N))); C->SetMaterial(0, M); C->SetCollisionEnabled(ECollisionEnabled::NoCollision); FTransform Bo(GetMesh()->GetSkeletalMeshAsset()->GetComposedRefPoseMatrix(FName(Bone))); Bo.SetScale3D(FVector::OneVector);
	C->SetupAttachment(GetMesh(), FName(Bone)); C->SetRelativeTransform(FTransform(Turn, At, Size / 100) * Bo.Inverse()); C->RegisterComponent(); AddInstanceComponent(C); return C;
}
void AFighter::Dress(EWho W, UMaterialInterface* Plain, UMaterialInterface* Glow)
{
	Who = W; auto* M = GetMesh(); M->SetSkeletalMesh(LoadObject<USkeletalMesh>(nullptr, TEXT("/Game/Characters/Mannequins/Meshes/SKM_Manny_Simple.SKM_Manny_Simple"))); M->VisibilityBasedAnimTickOption = EVisibilityBasedAnimTickOption::AlwaysTickPoseAndRefreshBones; M->SetAnimInstanceClass(UFightAnim::StaticClass()); An = Cast<UFightAnim>(M->GetAnimInstance());
	M->SetCollisionEnabled(W == EWho::Hero ? ECollisionEnabled::NoCollision : ECollisionEnabled::QueryAndPhysics); M->SetCollisionObjectType(ECC_PhysicsBody); M->SetCollisionResponseToAllChannels(ECR_Ignore); M->SetCollisionResponseToChannel(ECC_Visibility, ECR_Block); M->SetCollisionResponseToChannel(ECC_WorldStatic, ECR_Block); if (W == EWho::Hero) return;
	auto Col = [&](FLinearColor C, float Ro, float Me) { auto* D = UMaterialInstanceDynamic::Create(Plain, this); D->SetVectorParameterValue("Color", C); D->SetScalarParameterValue("Rough", Ro); D->SetScalarParameterValue("Metal", Me); return D; }; const bool bB = W == EWho::Bruiser;
	auto* Cloth = Col(bB ? FLinearColor(.014f, .012f, .011f) : FLinearColor(.009f, .011f, .015f), .7f, 0); auto* Plate = Col(bB ? FLinearColor(.06f, .034f, .016f) : FLinearColor(.028f, .034f, .046f), .32f, .7f); for (int32 I = 0; I < M->GetNumMaterials(); I++) M->SetMaterial(I, Cloth);
	Visor = UMaterialInstanceDynamic::Create(Glow, this); Visor->SetVectorParameterValue("Color", bB ? FLinearColor(1, .38f, .05f) : FLinearColor(1, .07f, .05f)); Visor->SetScalarParameterValue("Power", 9);
	const TCHAR* Cu = TEXT("Cube"); const TCHAR* Ba = TEXT("Sphere"); Part(TEXT("head"), Ba, FVector(0, 1.5f, 170), FVector(21, 25, 26), FRotator::ZeroRotator, Plate); Part(TEXT("head"), Cu, FVector(0, 12, 168), FVector(16, 4, 3.2f), FRotator::ZeroRotator, Visor); Part(TEXT("head"), Cu, FVector(0, 9, 160), FVector(13, 9, 8), FRotator::ZeroRotator, Plate);
	Part(TEXT("spine_04"), Cu, FVector(0, 11, 133), FVector(34, 9, 27), FRotator(0, 0, 8), Plate); Part(TEXT("spine_04"), Cu, FVector(0, -14, 132), FVector(30, 11, 36), FRotator::ZeroRotator, Plate); Part(TEXT("spine_04"), Cu, FVector(9, 16.2f, 136), FVector(6, 1, 1.6f), FRotator::ZeroRotator, Visor); Part(TEXT("pelvis"), Cu, FVector(0, 0, 95), FVector(38, 27, 17), FRotator::ZeroRotator, Plate); Part(TEXT("spine_02"), Cu, FVector(0, 1, 113), FVector(31, 24, 14), FRotator::ZeroRotator, Plate);
	for (float S : { -1.f, 1.f }) { const bool bR = S < 0; Part(bR ? TEXT("upperarm_r") : TEXT("upperarm_l"), Ba, FVector(S * 21, 0, 143), bB ? FVector(25, 24, 20) : FVector(17, 17, 14), FRotator::ZeroRotator, Plate); Part(bR ? TEXT("calf_r") : TEXT("calf_l"), Cu, FVector(S * 13, 6, 34), FVector(11, 7, 30), FRotator::ZeroRotator, Plate); Part(bR ? TEXT("thigh_r") : TEXT("thigh_l"), Cu, FVector(S * 12, 4, 70), FVector(17, 17, 30), FRotator::ZeroRotator, Plate); }
	if (bB) { SetActorScale3D(FVector(1.16f)); Hp = MaxHp = 260; GetCharacterMovement()->MaxWalkSpeed = 430; } else
	{
		GetCharacterMovement()->MaxWalkSpeed = 300; Gun = NewObject<UStaticMeshComponent>(this); Gun->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Game/Weapons/Rifle/Meshes/SM_Rifle.SM_Rifle"))); Gun->SetCollisionEnabled(ECollisionEnabled::NoCollision); Gun->SetupAttachment(M, "HandGrip_R"); Gun->RegisterComponent();
		Laser = NewObject<UStaticMeshComponent>(this); Laser->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cylinder.Cylinder"))); LaserM = UMaterialInstanceDynamic::Create(Glow, this); LaserM->SetVectorParameterValue("Color", FLinearColor(1, .03f, .02f)); Laser->SetMaterial(0, LaserM); Laser->SetCollisionEnabled(ECollisionEnabled::NoCollision); Laser->SetCastShadow(false); Laser->SetAbsolute(true, true, true); Laser->SetupAttachment(RootComponent); Laser->RegisterComponent(); Laser->SetVisibility(false);
	}
}
FVector AFighter::Heart() const { return bLimp || Hp <= 0 ? GetMesh()->GetBoneLocation("spine_03") : GetActorLocation() + FVector(0, 0, 38); }
void AFighter::Limp(FVector V, bool bFree)
{
	auto* M = GetMesh(); if (!bLimp) { bLimp = true; GetCharacterMovement()->StopMovementImmediately(); GetCharacterMovement()->DisableMovement(); GetCapsuleComponent()->SetCollisionEnabled(ECollisionEnabled::NoCollision); M->SetCollisionResponseToAllChannels(ECR_Block); M->SetCollisionResponseToChannel(ECC_Pawn, ECR_Ignore); M->SetCollisionResponseToChannel(ECC_Camera, ECR_Ignore); M->SetSimulatePhysics(true); if (Laser) Laser->SetVisibility(false); }
	LimpT = 0; AimT = WindT = -1; Burst = 0; An->Ask.Shot = nullptr; M->SetAllPhysicsLinearVelocity(V); LastV = V; if (bFree) Weight(false);
}
void AFighter::Weight(bool bOn) { auto* M = GetMesh(); M->SetEnableGravity(bOn); M->SetLinearDamping(bOn ? .02f : 1.1f); M->SetAngularDamping(bOn ? .3f : .6f); M->WakeAllRigidBodies(); }
void AFighter::Stand()
{
	auto* M = GetMesh(); FTransform Pe = M->GetBoneTransform("pelvis", RTS_World); FHitResult H; FVector At = Pe.GetLocation(); FCollisionQueryParams Q; Q.AddIgnoredActor(this); At.Z = 94 * GetActorScale3D().Z; At.Y = FMath::Clamp(At.Y, -505.0, 505.0);
	M->SnapshotPose(An->Snap); M->SetSimulatePhysics(false); M->SetCollisionResponseToAllChannels(ECR_Ignore); M->SetCollisionResponseToChannel(ECC_Visibility, ECR_Block); M->SetCollisionResponseToChannel(ECC_WorldStatic, ECR_Block); GetCapsuleComponent()->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics); SetActorLocation(At, false, nullptr, ETeleportType::ResetPhysics);
	M->AttachToComponent(RootComponent, FAttachmentTransformRules::KeepWorldTransform); M->SetRelativeTransform(FTransform(FRotator(0, -90, 0), FVector(0, 0, -92))); GetCharacterMovement()->SetMovementMode(MOVE_Walking); int32 I = An->Snap.BoneNames.Find("pelvis"); if (I != INDEX_NONE) An->Snap.LocalTransforms[I] = Pe.GetRelativeTransform(M->GetComponentTransform()); if (An->Snap.LocalTransforms.Num()) An->Snap.LocalTransforms[0] = FTransform::Identity; An->Ask.SnapW = 1; bLimp = false; StandT = .9f; FloatT = 0;
}
