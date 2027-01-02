#include "Street.h"
#include "Fight.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/PostProcessComponent.h"
#include "Components/RectLightComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/SpotLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Animation/AnimInstance.h"
#include "Animation/AnimSequence.h"
#include "Components/AudioComponent.h"
#include "Sound/SoundWave.h"
#include "Engine/Engine.h"
#include "Engine/StaticMesh.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/Texture2D.h"
#include "Engine/TextureCube.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/SpectatorPawn.h"
#include "HAL/FileManager.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/CommandLine.h"
#include "Misc/Paths.h"
#include "ProceduralMeshComponent.h"
#include "RHI.h"
#include "RHIStats.h"
#include "UnrealClient.h"

static FVector G(float X, float Y, float Z) { return FVector(-Z * 100, X * 100, Y * 100); }       // Godot metres -> Unreal centimetres
static FVector G(const FVector& V) { return G(V.X, V.Y, V.Z); }
static FVector GD(const FVector& V) { return FVector(-V.Z, V.X, V.Y); }                            // a direction
static UMaterialInterface* Base(const TCHAR* N) { return LoadObject<UMaterialInterface>(nullptr, *FString::Printf(TEXT("/Game/Mat/%s.%s"), N, N)); }
static UTexture2D* Tex(const FString& N) { return LoadObject<UTexture2D>(nullptr, *FString::Printf(TEXT("/Game/Tex/%s.%s"), *N, *N)); }
static float Hash(FVector3f P) { float V = FMath::Sin(P | FVector3f(127.1f, 311.7f, 74.7f)) * 43758.5453f; return V - FMath::FloorToFloat(V); }
static float N3(FVector3f P) { FVector3f I(FMath::FloorToFloat(P.X), FMath::FloorToFloat(P.Y), FMath::FloorToFloat(P.Z)), F = P - I; F = F * F * (FVector3f(3) - 2 * F); auto H = [&](float X, float Y, float Z) { return Hash(I + FVector3f(X, Y, Z)); };
	return FMath::Lerp(FMath::Lerp(FMath::Lerp(H(0,0,0), H(1,0,0), F.X), FMath::Lerp(H(0,1,0), H(1,1,0), F.X), F.Y), FMath::Lerp(FMath::Lerp(H(0,0,1), H(1,0,1), F.X), FMath::Lerp(H(0,1,1), H(1,1,1), F.X), F.Y), F.Z); }
static void Put(AActor* A, USceneComponent* C) { C->SetupAttachment(A->GetRootComponent()); C->RegisterComponent(); A->AddInstanceComponent(C); }

// --- him --------------------------------------------------------------------------------------------------------------
AOrb::AOrb() { PrimaryActorTick.bCanEverTick = true; RootComponent = CreateDefaultSubobject<USceneComponent>("Root"); }
static void TubeMesh(const TArray<FVector>& P, float Rad, TArray<FVector>& V, TArray<int32>& I, TArray<FVector>& N)
{
	const int32 S = 6; for (int32 K = 0; K < P.Num(); K++) { FVector D = (P[FMath::Min(K + 1, P.Num() - 1)] - P[FMath::Max(K - 1, 0)]).GetSafeNormal(); FVector A, B; D.FindBestAxisVectors(A, B); const int32 B0 = V.Num();
		for (int32 J = 0; J < S; J++) { float W = J * TWO_PI / S; FVector O = A * FMath::Cos(W) + B * FMath::Sin(W); V.Add(P[K] + O * Rad); N.Add(O); }
		if (K) for (int32 J = 0; J < S; J++) { int32 A0 = B0 - S + J, A1 = B0 - S + (J + 1) % S, C0 = B0 + J, C1 = B0 + (J + 1) % S; I.Append({ A0, C0, A1, A1, C0, C1 }); } }
}
void AOrb::BeginPlay()
{
	Super::BeginPlay(); Shell = NewObject<UProceduralMeshComponent>(this); Put(this, Shell); TArray<FVector> V, N; TArray<FVector2D> U0, U1; TArray<int32> I; const int32 W = 160, H = 100;
	for (int32 J = 0; J <= H; J++) for (int32 K = 0; K <= W; K++) { float A = K * TWO_PI / W, B = J * PI / H; FVector3f D(FMath::Sin(B) * FMath::Cos(A), FMath::Cos(B), FMath::Sin(B) * FMath::Sin(A)); float E = FVector2f(D.X + .10f, D.Y - .06f).Size(); float Sunk = D.Z < 0 ? FMath::SmoothStep(-.47f, -.43f, -E) * .10f - FMath::SmoothStep(0.f, .045f, .045f - FMath::Abs(E - .50f)) * .035f : 0;
		float Dent = N3(D * 2.3f) * .6f + N3(D * 6) * .25f + N3(D * 17) * .10f; float Ra = 11.5f * (1 - Sunk + (Dent - .5f) * .07f * (E > .5f ? 1 : 0)); V.Add(FVector(-D.Z, D.X, D.Y) * Ra); U0.Add(FVector2D(D.X, D.Y)); U1.Add(FVector2D(D.Z, 0)); }
	for (int32 J = 0; J < H; J++) for (int32 K = 0; K < W; K++) { int32 A = J * (W + 1) + K, B = A + W + 1; I.Append({ A, A + 1, B, B, A + 1, B + 1 }); }
	N.Init(FVector::ZeroVector, V.Num()); for (int32 K = 0; K < I.Num(); K += 3) { FVector F = (V[I[K + 2]] - V[I[K]]) ^ (V[I[K + 1]] - V[I[K]]); for (int32 J = 0; J < 3; J++) N[I[K + J]] += F; } for (int32 K = 0; K < V.Num(); K++) { N[K] = N[K].GetSafeNormal(); if ((N[K] | V[K]) < 0) N[K] = -N[K]; }
	for (int32 J = 0; J <= H; J++) { int32 A = J * (W + 1); FVector M = (N[A] + N[A + W]).GetSafeNormal(); N[A] = N[A + W] = M; }
	TArray<FLinearColor> C; TArray<FProcMeshTangent> Tg; Shell->CreateMeshSection_LinearColor(0, V, I, N, U0, U1, {}, {}, C, Tg, false); auto* M = UMaterialInstanceDynamic::Create(Base(TEXT("M_Shell")), this); Shell->SetMaterial(0, M);
	Dots = UTexture2D::CreateTransient(21, 21, PF_B8G8R8A8); Dots->SRGB = false; Dots->Filter = TF_Nearest; Dots->UpdateResource(); Px.Init(FColor::Black, 441); M->SetTextureParameterValue("Face", Dots);
	auto Part = [&](const TCHAR* Mesh, FVector At, FVector Scale, UMaterialInterface* Mt, FRotator Ro = FRotator::ZeroRotator) { auto* S = NewObject<UStaticMeshComponent>(this); S->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, *FString::Printf(TEXT("/Engine/BasicShapes/%s.%s"), Mesh, Mesh))); S->SetMaterial(0, Mt); S->SetRelativeTransform(FTransform(Ro, At, Scale)); S->SetCollisionEnabled(ECollisionEnabled::NoCollision); Put(this, S); return S; };
	Part(TEXT("Sphere"), FVector::ZeroVector, FVector(.15f), Base(TEXT("M_Inner"))); auto* Metal = UMaterialInstanceDynamic::Create(Base(TEXT("M_Plain")), this); Metal->SetVectorParameterValue("Color", FLinearColor(.09f, .085f, .08f)); Metal->SetScalarParameterValue("Metal", .8f); Metal->SetScalarParameterValue("Rough", .35f);
	for (float S : { -1.f, 1.f }) Part(TEXT("Cylinder"), FVector(0, S * 11.8f, 0), FVector(.06f, .06f, .03f), Metal, FRotator(0, 0, 90));
	for (int32 K = 0; K < 7; K++) { FVector At = GD(FVector(8 + .6f * K, 7.2f + 1.4f * FMath::Sin(K * 2.f), -5.5f + 2.5f * FMath::Cos(K * 3.f))); BitAt.Add(At); Bits.Add(Part(TEXT("Cone"), At, FVector(.022f, .006f, .026f) * (.35f + .15f * (K % 4)), Metal)); }
	Wires = NewObject<UProceduralMeshComponent>(this); Put(this, Wires); TArray<FVector> WV, WN; TArray<int32> WI;
	for (int32 K = 0; K < 22; K++) { float A = K * 2.4f; FVector Ro = K < 15 ? FVector(FMath::Cos(A) * 5, -9.5f, FMath::Sin(A) * 5) : FVector(10, 3 - (K - 15) * 1.4f, 2 * (K % 3)); FVector D(FMath::Cos(A) * 4, -6 - 2.2f * (K % 5), FMath::Sin(A) * 4); TArray<FVector> P; for (int32 J = 0; J < 9; J++) { float U = J / 8.f; P.Add(GD(Ro + FVector(D.X * U * U, D.Y * U, D.Z * FMath::Sin(U * 3)))); } TubeMesh(P, .19f, WV, WI, WN); }
	TArray<FVector2D> E2; Wires->CreateMeshSection_LinearColor(0, WV, WI, WN, E2, C, Tg, false); Wires->SetMaterial(0, Metal);
	Light = NewObject<URectLightComponent>(this); Light->SetIntensityUnits(ELightUnits::Candelas); Light->SetIntensity(1); Light->SetSourceWidth(8); Light->SetSourceHeight(8); Light->SetBarnDoorLength(0); Light->SetAttenuationRadius(400); Light->SetLightColor(FLinearColor(.7f, .95f, 1)); Light->SetRelativeLocation(FVector(14, 0, 0)); Light->SetCastShadows(false); Put(this, Light);
}
void AOrb::Tick(float Dt)
{
	Super::Tick(Dt); T += Dt; FVector Want = Spot + FVector(0, 0, FMath::Sin(T * 1.7f) * 2.5f); SetActorLocation(bSnap ? Want : FMath::Lerp(GetActorLocation(), Want, 1 - FMath::Exp(-Dt * 7)));
	FRotator L = (LookAt - GetActorLocation()).Rotation(); SetActorRotation(bSnap ? L.Quaternion() : FQuat::Slerp(GetActorQuat(), L.Quaternion(), 1 - FMath::Exp(-Dt * 6)));
	for (int32 K = 0; K < Bits.Num(); K++) { Bits[K]->SetRelativeLocation(BitAt[K] + FVector(FMath::Sin(T * .6f + K), FMath::Sin(T + K), FMath::Cos(T * .8f + K * 2)) * .6f); Bits[K]->AddLocalRotation(FRotator(20, 30, 10) * Dt * .4f); }
	Face(Dt);
}
void AOrb::Face(float Dt)
{
	static const TMap<FName, TArray<float>> Moods = { { "bored", { .52f,.05f,0,0,.1f,.34f,1,0 } }, { "contempt", { .42f,.3f,.28f,.22f,.1f,.3f,1,0 } }, { "angry", { .34f,.16f,.75f,0,.1f,.24f,1.3f,.02f } }, { "startled", { -.1f,-.1f,0,0,0,.2f,1.2f,0 } } };
	const TArray<float>& M = Moods[Mood]; for (int32 K = 0; K < 8; K++) Now[K] = FMath::Lerp(Now[K], M[K], 1 - FMath::Exp(-Dt * 14)); Blink -= Dt; if (Blink < -.13f) Blink = FMath::FRandRange(1.8f, 5.f); float Cl = Blink < 0 ? 1 : Now[0];
	for (int32 J = 0; J < 21; J++) for (int32 I = 0; I < 21; I++) { float U = (I + .5f) / 21 * 2 - 1, V = (J + .5f) / 21 * 2 - 1, L = U * U / .74f + V * V / .62f < 1 ? 1 : 0; if (V < -.82f + 1.64f * Cl * .5f * (1 + Now[0]) + Now[2] * U * .55f && Cl > -.05f) L = 0; if (V > .82f - .82f * Now[1]) L = 0;
		if (Cl > .85f) L = J == 10 && FMath::Abs(U) < .72f ? 1 : 0; else if (FVector2f(U - Now[3], (V - Now[4]) * .9f).Size() < Now[5]) L = 0; if (FMath::FRand() < Now[7]) L = FMath::FRand(); if ((I * 7 + J * 13) % 61 == 0) L = 0; uint8 B = (uint8)FMath::Clamp(L * Now[6] * 200, 0.f, 255.f); Px[J * 21 + I] = FColor(B, B, B, 255); }
	auto* Reg = new FUpdateTextureRegion2D(0, 0, 0, 0, 21, 21); auto* Data = new TArray<FColor>(Px); Dots->UpdateTextureRegions(0, 1, Reg, 21 * 4, 4, (uint8*)Data->GetData(), [Data](uint8*, const FUpdateTextureRegion2D* Rg) { delete Data; delete Rg; }); Light->SetIntensity(Lamp * 1.2f * Now[6]);
}

// --- the street -------------------------------------------------------------------------------------------------------
AStreet::AStreet() { PrimaryActorTick.bCanEverTick = true; RootComponent = CreateDefaultSubobject<USceneComponent>("Root"); }
UMaterialInstanceDynamic* AStreet::Mat(const FString& K, const TCHAR* B) { if (auto** F = Mats.Find(K)) return *F; auto* M = UMaterialInstanceDynamic::Create(Base(B), this); Mats.Add(K, M); return M; }
UMaterialInstanceDynamic* AStreet::Grime(const TCHAR* Tx, FLinearColor C, float Metal, float Wet, float Scale) { auto* M = Mat(FString::Printf(TEXT("%s%s%.2f%.2f%.2f"), Tx, *C.ToString(), Metal, Wet, Scale), TEXT("M_Grime")); M->SetTextureParameterValue("Tex", Tex(Tx)); M->SetVectorParameterValue("Tint", C); M->SetScalarParameterValue("Metal", Metal); M->SetScalarParameterValue("Wet", Wet); M->SetScalarParameterValue("Scale", Scale); return M; }
UMaterialInstanceDynamic* AStreet::Front(const FString& T2) { auto* M = Mat("front" + T2, TEXT("M_Front")); M->SetTextureParameterValue("Tex", Tex(T2)); M->SetTextureParameterValue("NTex", Tex(T2 + "_n")); M->SetTextureParameterValue("RTex", Tex(T2 + "_r")); return M; }
UMaterialInstanceDynamic* AStreet::Glow(FLinearColor C, float P) { auto* M = Mat(FString::Printf(TEXT("glow%s%.1f"), *C.ToString(), P), TEXT("M_Glow")); M->SetVectorParameterValue("Color", C); M->SetScalarParameterValue("Power", P); return M; }
UMaterialInstanceDynamic* AStreet::Pic(const FString& T2, float P, float A, bool bOwn) { auto* M = Mat(FString::Printf(TEXT("pic%s%d"), *T2, bOwn ? Mats.Num() : -1), TEXT("M_Pic")); M->SetTextureParameterValue("Tex", Tex(T2)); M->SetScalarParameterValue("Power", P); M->SetScalarParameterValue("Albedo", A); return M; }
void AStreet::Add(const FString& Key, UStaticMesh* M, UMaterialInterface* Mt, const FTransform& X, bool bOver, bool bShadow)
{
	FString K = Key + Mt->GetName() + (bOver ? "o" : ""); auto** F = Many.Find(K); UInstancedStaticMeshComponent* C = F ? *F : nullptr;
	if (!C) { C = NewObject<UInstancedStaticMeshComponent>(this); C->SetStaticMesh(M); C->SetMaterial(0, Mt); C->SetCollisionEnabled(ECollisionEnabled::NoCollision); C->SetCastShadow(bShadow); Put(this, C); Many.Add(K, C); if (bOver) Overhead.Add(C); } C->AddInstance(X);
}
void AStreet::Box(FVector S, UMaterialInterface* M, FVector At, FRotator Ro, bool bOver) { Add("box", Cube, M, FTransform(Ro, G(At), FVector(S.Z, S.X, S.Y)), bOver); }
void AStreet::Cyl(float Rad, float H, UMaterialInterface* M, FVector At, FVector Axis, bool bOver, bool bShadow) { Add("cyl", Tube, M, FTransform(FQuat::FindBetweenNormals(FVector::UpVector, GD(Axis).GetSafeNormal()), G(At), FVector(Rad * 2, Rad * 2, H)), bOver, bShadow); }
void AStreet::Dot(FVector S, UMaterialInterface* M, FVector At, bool bShadow) { Add("ball", Ball, M, FTransform(FRotator(R.FRandRange(0, 360), R.FRandRange(0, 360), 0), G(At), FVector(S.Z, S.X, S.Y)), false, bShadow); }
UStaticMeshComponent* AStreet::Quad(FVector2D S, UMaterialInterface* M, FVector At, FVector Facing, bool bShadow)
{
	FVector F = GD(Facing).GetSafeNormal(), Up = FMath::Abs(F.Z) > .9f ? FVector(1, 0, 0) : FVector::UpVector, Ri = (Up ^ (-F)).GetSafeNormal(), Dn = F ^ Ri; auto* C = NewObject<UStaticMeshComponent>(this); C->SetStaticMesh(Flat); C->SetMaterial(0, M); C->SetCollisionEnabled(ECollisionEnabled::NoCollision); C->SetCastShadow(bShadow);
	FMatrix Mx(Ri, Dn, F, FVector::ZeroVector); C->SetRelativeTransform(FTransform(Mx.ToQuat(), G(At), FVector(S.X, S.Y, 1))); Put(this, C); return C;
}
URectLightComponent* AStreet::Rect(FLinearColor C, float Cd, float Range, FVector At, FVector Dir, FVector2D S, float Fog, bool bShadow)
{
	auto* L = NewObject<URectLightComponent>(this); L->SetIntensityUnits(ELightUnits::Candelas); L->SetIntensity(Cd); L->SetLightColor(C); L->SetAttenuationRadius(Range * 100); L->SetSourceWidth(S.X * 100); L->SetSourceHeight(S.Y * 100); L->SetBarnDoorLength(0); L->SetCastShadows(bShadow); L->SetVolumetricScatteringIntensity(Fog); L->SetRelativeLocationAndRotation(G(At), GD(Dir).Rotation()); Put(this, L); return L;
}
UPointLightComponent* AStreet::Omni(FLinearColor C, float Cd, float Range, FVector At, float Fog, bool bShadow)
{
	auto* L = NewObject<UPointLightComponent>(this); L->SetIntensityUnits(ELightUnits::Candelas); L->SetIntensity(Cd); L->SetLightColor(C); L->SetAttenuationRadius(Range * 100); L->SetSourceRadius(5); L->SetCastShadows(bShadow); L->SetVolumetricScatteringIntensity(Fog); L->SetRelativeLocation(G(At)); Put(this, L); return L;
}
void AStreet::Build()
{
	R.Initialize(7); auto Ms = [](const TCHAR* N) { return LoadObject<UStaticMesh>(nullptr, *FString::Printf(TEXT("/Engine/BasicShapes/%s.%s"), N, N)); }; Cube = Ms(TEXT("Cube")); Ball = Ms(TEXT("Sphere")); Tube = Ms(TEXT("Cylinder")); Flat = Ms(TEXT("Plane"));
	Quad(FVector2D(60, 112), Base(TEXT("M_Ground")), FVector(0, 0, -28), FVector(0, 1, 0)); Wall(-1); Wall(1); FarEnd(); Stalls(); SignsUp(); Cables(); Litter(); Behind();
}
void AStreet::Wall(float Sd, float From, int32 Count)
{
	const TCHAR* Fr[] = { TEXT("facade_a"), TEXT("facade_b"), TEXT("facade_c"), TEXT("facade_d"), TEXT("facade_e") }; auto* Metal = Grime(TEXT("rust"), FLinearColor(.55f, .55f, .55f), .6f, .8f); auto* Dark = Grime(TEXT("concrete"), FLinearColor(.5f, .52f, .52f), 0, .7f); auto* Ac = Grime(TEXT("rust"), FLinearColor(.9f, .95f, .9f), .3f, .6f, .9f); const FVector In(-Sd, 0, 0), Up(0, 1, 0), Al(0, 0, 1);
	for (int32 C = 0; C < Count; C++)
	{
		float Z = From - C * 6, Ou = R.FRandRange(0, .5f);
		for (int32 F = 0; F < 7; F++)
		{
			float Y = 6.3f + F * 6, X = Sd * (5.9f - Ou - (F ? R.FRandRange(-.2f, 1.f) : 0)); Quad(FVector2D(6, 6), Front(Fr[R.RandRange(0, 4)]), FVector(X, Y, Z), In); Box(FVector(3, 6, 5.98f), Dark, FVector(X + Sd * 1.52f, Y, Z)); Box(FVector(.35f, .28f, 6), Metal, FVector(X, Y - 3, Z));
			if (R.FRand() < .75f) Cyl(.09f, 6, Metal, FVector(X - Sd * .12f, Y, Z + R.FRandRange(-2.8f, 2.8f)), Up); if (R.FRand() < .3f) Cyl(.28f, 6, Metal, FVector(X - Sd * .3f, Y, Z + R.FRandRange(-2.6f, 2.6f)), Up); if (R.FRand() < .3f) Cyl(.28f, 6, Metal, FVector(X - Sd * .35f, Y + R.FRandRange(-2, 2), Z), Al);
			for (int32 K = R.RandRange(0, 3); K > 0; K--) Box(FVector(.55f, .62f, .95f), Ac, FVector(X - Sd * .28f, Y + R.FRandRange(-2.2f, 2.2f), Z + R.FRandRange(-2.3f, 2.3f)));
			if (F && R.FRand() < .45f) { float By = Y - 1.4f, Bx = X - Sd * .5f; Box(FVector(1, .1f, 3.4f), Dark, FVector(Bx, By, Z)); for (float H : { .45f, .9f }) Box(FVector(.03f, .03f, 3.4f), Metal, FVector(Bx - Sd * .48f, By + H, Z)); for (int32 B = 0; B < 12; B++) Box(FVector(.025f, .9f, .025f), Metal, FVector(Bx - Sd * .48f, By + .45f, Z - 1.65f + B * .3f)); }
			if (R.FRand() < .55f) Quad(FVector2D(R.FRandRange(.5f, 1.1f), R.FRandRange(.6f, 1)), Glow(R.FRand() < .75f ? FLinearColor(1, .5f, .18f) : FLinearColor(.4f, .85f, 1), FMath::RoundToFloat(R.FRandRange(1, 4)) * .5f), FVector(X - Sd * .03f, Y + R.FRandRange(-2, 2), Z + R.FRandRange(-2.2f, 2.2f)), In);
		}
		float Sx = Sd * 5.75f; Quad(FVector2D(6, 3.4f), Front(R.FRand() < .5f ? TEXT("shop_a") : TEXT("shop_b")), FVector(Sx, 1.7f, Z), In); Box(FVector(2, 3.4f, 5.98f), Dark, FVector(Sx + Sd * 1.02f, 1.7f, Z)); Box(FVector(.5f, 3.4f, .4f), Metal, FVector(Sx, 1.7f, Z + 3));
		Box(FVector(1.5f, .06f, 5), Grime(TEXT("rust"), FLinearColor(.8f, .85f, .88f), .5f, .9f, .8f), FVector(Sd * 4.9f, 3.25f, Z), FRotator(0, 0, -Sd * 9), true); if (C % 2 == 0) Quad(FVector2D(.9f, 1.3f), Pic(FString::Printf(TEXT("poster_%d"), 1 + (C / 2 + (Sd > 0)) % 4), 0, .6f), FVector(Sx - Sd * .27f, 1.6f, Z + 2.55f), In);
	}
}
/** The street behind him, which only the close-ups look at. Built last, so the rest stays exactly as it was. */
void AStreet::Behind()
{
	R.Initialize(23); Wall(-1, 35, 5); Wall(1, 35, 5); const FVector Bk(0, 0, -1);
	struct S { const TCHAR* N; float X, Y, Z, H; FLinearColor C; }; for (S V : { S{ TEXT("bar"), -2.6f, 3.6f, 13, 2.0f, FLinearColor(1, .08f, .35f) }, S{ TEXT("noodles"), 3.0f, 3.1f, 10, 1.0f, FLinearColor(1, .42f, .08f) }, S{ TEXT("hotel"), 2.6f, 5.5f, 19, 3.6f, FLinearColor(.08f, .75f, .95f) }, S{ TEXT("open"), -3.3f, 2.6f, 20, .9f, FLinearColor(.12f, 1, .4f) }, S{ TEXT("pharmacy"), -1.9f, 5.2f, 27, 2.4f, FLinearColor(.12f, 1, .4f) } })
	{ auto* Tx = Tex(FString("sign_") + V.N); float W = V.H * Tx->GetSizeX() / Tx->GetSizeY(); FVector At(V.X, V.Y, V.Z); Quad(FVector2D(W, V.H), Pic(FString("sign_") + V.N, 3.2f, .01f, true), At, Bk); Rect(V.C, 3 + W * V.H * 3.5f, 9, At - FVector(0, 0, .12f), Bk, FVector2D(W, V.H), 1.2f); }
	for (float Z : { 9.f, 15.f, 22.f }) for (float Sd : { -1.f, 1.f }) { for (int32 B = 0; B < 3; B++) Dot(FVector(.1f, .11f, .1f), Glow(FLinearColor(1, .55f, .2f), 14), FVector(Sd * 3, 2.05f, Z + B), false); Omni(FLinearColor(1, .5f, .16f), 14, 6, FVector(Sd * 3, 1.9f, Z + 1), 1.3f); }
	Box(FVector(14, 30, 1), Grime(TEXT("rust"), FLinearColor(.25f, .25f, .27f)), FVector(0, 15, 39));
}
void AStreet::FarEnd()
{
	Screen = Mat("screen", TEXT("M_Screen")); Screen->SetScalarParameterValue("Power", 9); Quad(FVector2D(10.4f, 14.4f), Screen, FVector(.3f, 13.6f, -46), FVector(0, 0, 1)); Box(FVector(10.9f, 14.9f, .8f), Grime(TEXT("rust"), FLinearColor(.4f, .4f, .4f), .6f), FVector(.3f, 13.6f, -46.5f)); Rect(FLinearColor(.5f, .95f, 1), 520, 62, FVector(.3f, 13.6f, -45.8f), FVector(0, 0, 1), FVector2D(10, 14), .5f, true);
	auto* S = NewObject<USpotLightComponent>(this); S->SetIntensityUnits(ELightUnits::Candelas); S->SetIntensity(5200); S->SetLightColor(FLinearColor(.72f, .97f, 1)); S->SetAttenuationRadius(9000); S->SetOuterConeAngle(20); S->SetInnerConeAngle(8); S->SetVolumetricScatteringIntensity(1.1f); FVector At = G(1.5f, 23, -45.5f); S->SetRelativeLocationAndRotation(At, (G(-.5f, 0, -14) - At).Rotation()); Put(this, S);
	struct TW { float X, H, W; }; for (TW W : { TW{ -13, 62, 11 }, TW{ 12, 78, 13 }, TW{ 0, 96, 16 } }) { FVector C(W.X, W.H / 2, -78 - FMath::Abs(W.X)); Box(FVector(W.W, W.H, 10), Grime(TEXT("rust"), FLinearColor(.2f, .22f, .24f)), C); for (int32 I = 0; I < 90; I++) Box(FVector(.5f, .35f, .1f), I % 2 ? Glow(FLinearColor(.5f, .9f, 1), 2.5f) : Glow(FLinearColor(1, .55f, .25f), 2.5f), C + FVector(R.RandRange(-5, 5) * W.W / 12, R.RandRange(-20, 20) * W.H / 42, 5.05f)); }
}
void AStreet::Strip(FVector At, float Len, FLinearColor C, float E, FVector Along, bool bFlick, bool bOver)
{
	auto* M = Mat(FString::Printf(TEXT("strip%d"), bFlick ? Mats.Num() : (int32)(C.R * 100)), TEXT("M_Glow")); M->SetVectorParameterValue("Color", C); M->SetScalarParameterValue("Power", 7); Cyl(.022f, Len, M, At, Along, bOver, false); FVector S = Along.Z > .5f ? FVector(.1f, .05f, Len + .1f) : FVector(Len + .1f, .05f, .1f); Box(S, Grime(TEXT("rust"), FLinearColor(.6f, .6f, .6f), .5f), At + FVector(0, .05f, 0), FRotator::ZeroRotator, bOver);
	auto* L = Rect(C, E, 6, At, FVector(0, -1, 0), FVector2D(Len, .12f), .6f); if (Along.X > .5f) L->SetRelativeRotation(FRotationMatrix::MakeFromXY(FVector(0, 0, -1), GD(Along)).ToQuat()); else L->SetRelativeRotation(FRotationMatrix::MakeFromXY(FVector(0, 0, -1), GD(Along)).ToQuat()); if (bFlick) Flicks.Add({ L, M, E, 7, R.FRand() * 50 });
}
void AStreet::Stalls()
{
	auto* Tarp = Mat("tarp", TEXT("M_Tarp")); auto* Metal = Grime(TEXT("rust"), FLinearColor(.8f, .85f, .85f), .7f, .9f, .8f); auto* Crate = Grime(TEXT("rust"), FLinearColor(.9f, .7f, .45f), 0, .3f, 1.5f); auto* Pot = Grime(TEXT("rust"), FLinearColor::White, .9f, 1, 1.5f); const FLinearColor Fo[] = { { .75f, .3f, .08f }, { .7f, .62f, .45f }, { .35f, .42f, .12f }, { .55f, .12f, .08f } }; int32 I = 0;
	for (FVector2D S : { FVector2D(-1, 2.5f), FVector2D(1, .5f), FVector2D(-1, -4.5f), FVector2D(1, -7), FVector2D(-1, -12), FVector2D(1, -14.5f), FVector2D(1, -20.5f), FVector2D(-1, -40), FVector2D(1, -43) })
	{
		float Sd = S.X, Z = S.Y, X = Sd * 3.75f; Box(FVector(1.1f, .9f, 3), Metal, FVector(X - Sd * .25f, .45f, Z)); Box(FVector(1.3f, .06f, 3.2f), Metal, FVector(X - Sd * .25f, .93f, Z)); for (float Pz : { -1.7f, 1.7f }) for (float Px : { -.95f, .95f }) Box(FVector(.05f, 2.7f, .05f), Metal, FVector(X + Px, 1.35f, Z + Pz));
		Quad(FVector2D(4, 2.9f), Tarp, FVector(X - Sd * .25f, 2.68f, Z), FVector(-Sd * .2f, 1, R.FRandRange(-.05f, .05f)), true); Quad(FVector2D(3.9f, .45f), Tarp, FVector(X - Sd * 1.66f, 2.2f, Z), FVector(-Sd, 0, 0), true); if (I % 2 == 0) Strip(FVector(X - Sd * .2f, 2.32f, Z), 1.5f, FLinearColor(1, .8f, .5f), 14, FVector(0, 0, 1), I % 4 == 2, false);
		for (int32 B = 0; B < 3; B++) { FVector At(X - Sd * .85f, 2.05f - .05f * (B % 2), Z - 1.2f + B * 1.2f); Dot(FVector(.1f, .11f, .1f), Glow(FLinearColor(1, .55f, .2f), 14), At, false); Box(FVector(.012f, .5f, .012f), Metal, At + FVector(0, .3f, 0)); } Lamps.Add(Omni(FLinearColor(1, .5f, .16f), 17, 6.5f, FVector(X - Sd * .8f, 1.95f, Z), 1.3f, I < 4));
		Cyl(.24f, .34f, Pot, FVector(X - Sd * .25f, 1.13f, Z + .6f), FVector(0, 1, 0));
		for (int32 T2 = 0; T2 < 3; T2++) { float Tz = Z - 1.25f + T2 * .62f; Box(FVector(.8f, .1f, .52f), Crate, FVector(X - Sd * .3f, 1, Tz)); int32 K = (I + T2) % 4; auto* M = Mat(FString::Printf(TEXT("food%d"), K), TEXT("M_Plain")); M->SetVectorParameterValue("Color", Fo[K]); M->SetScalarParameterValue("Rough", .35f); for (int32 N = 0; N < 46; N++) { float A = R.FRand() * TWO_PI, Ra = FMath::Sqrt(R.FRand()); Dot(FVector(.09f, .08f, .09f), M, FVector(X - Sd * .3f + FMath::Cos(A) * Ra * .34f, 1.06f + (1 - Ra) * .1f, Tz + FMath::Sin(A) * Ra * .2f)); } }
		for (int32 K = 0; K < 3; K++) { float C = R.FRandRange(.4f, .6f); Box(FVector(C, C * .8f, C), Crate, FVector(X + Sd * .5f, C * .4f + (K / 2) * .5f, Z - 2.3f + K * .5f), FRotator(0, R.FRandRange(0, 60), 0)); } if (I % 2) Steam(FVector(X - Sd * .3f, 1.1f, Z + .6f), .5f, 14); I++;
	}
}
void AStreet::SignsUp()
{
	struct S { const TCHAR* N; float Sd, Z, Y; FLinearColor C; float H; bool F; }; const FLinearColor Am(1, .42f, .08f), Cy(.08f, .75f, .95f), Pi(1, .08f, .35f), Gr(.12f, 1, .4f), Re(1, .08f, .04f), Wh(.55f, .8f, 1); auto* Me = Grime(TEXT("rust"), FLinearColor(.35f, .35f, .35f), .5f);
	for (S V : { S{ TEXT("noodles"), -1, -1, 4.9f, Am, .95f, false }, S{ TEXT("repair"), 1, -2.5f, 6.4f, Cy, 2.4f, false }, S{ TEXT("pawn"), -1, -8.5f, 6.8f, Pi, 3.2f, true }, S{ TEXT("open"), 1, -10.5f, 3.9f, Gr, 1, false }, S{ TEXT("men"), 1, -5.5f, 5.2f, Re, 1.6f, false }, S{ TEXT("scrap"), -1, -16, 4.7f, Re, 1.1f, true }, S{ TEXT("hotel"), 1, -18.5f, 9.5f, Cy, 4.6f, true }, S{ TEXT("bar"), -1, -22, 7, Pi, 2.6f, false }, S{ TEXT("pharmacy"), 1, -29, 6, Gr, 2.6f, false }, S{ TEXT("rooms"), -1, -33, 5.5f, Wh, 1.1f, false }, S{ TEXT("pawn"), 1, -38, 8, Pi, 3.4f, false } })
	{
		auto* Tx = Tex(FString("sign_") + V.N); float W = V.H * Tx->GetSizeX() / Tx->GetSizeY(); auto* M = Pic(FString("sign_") + V.N, 3.2f, .01f, true); FVector At(V.Sd * (4.65f - W / 2), V.Y, V.Z); auto* Fa = Quad(FVector2D(W, V.H), M, At, FVector(0, 0, 1)); auto* Bx = NewObject<UStaticMeshComponent>(this); Bx->SetStaticMesh(Cube); Bx->SetMaterial(0, Me); Bx->SetCollisionEnabled(ECollisionEnabled::NoCollision); Bx->SetRelativeTransform(FTransform(FRotator::ZeroRotator, G(At - FVector(0, 0, .09f)), FVector(.14f, W + .06f, V.H + .06f))); Put(this, Bx);
		Signs.Add({ V.Z, Fa, Bx }); Box(FVector(.9f, .06f, .06f), Me, FVector(V.Sd * 5.1f, V.Y + V.H * .3f, V.Z - .08f)); float E = 3 + W * V.H * 3.5f; auto* L = Rect(V.C, E, 9, At + FVector(0, 0, .12f), FVector(0, 0, 1), FVector2D(W, V.H), 1.2f); if (V.F) Flicks.Add({ L, M, E, 3.2f, R.FRand() * 50 });
	}
}
void AStreet::Rope(TArray<FVector> P, float Rad, UMaterialInterface* M, bool bOver) { for (int32 K = 1; K < P.Num(); K++) { FVector D = P[K] - P[K - 1]; Cyl(Rad, D.Size() * 1.02f, M, (P[K] + P[K - 1]) / 2, D.GetSafeNormal(), bOver); } }
void AStreet::Cables()
{
	auto* M = Mat("cable", TEXT("M_Plain")); M->SetVectorParameterValue("Color", FLinearColor(.02f, .02f, .022f)); for (int32 I = 0; I < 46; I++) { float Z = R.FRandRange(-44, 6), Y = R.FRandRange(5, 17), S = R.FRandRange(.4f, 1.8f); FVector A(-5, Y, Z), B(5, Y + R.FRandRange(-2, 2), Z + R.FRandRange(-5, 5)); TArray<FVector> P; for (int32 K = 0; K <= 14; K++) P.Add(FMath::Lerp(A, B, K / 14.f) - FVector(0, S * FMath::Sin(PI * K / 14), 0)); Rope(P, R.FRandRange(.01f, .035f), M, true); }
	for (int32 I = 0; I < 6; I++) { float Z = -3.f - I * 8, H = 7.5f + (I % 3) * 2.4f; Box(FVector(10.5f, .22f, .3f), Grime(TEXT("rust"), FLinearColor(.45f, .45f, .45f), .6f), FVector(0, H, Z), FRotator::ZeroRotator, true); Strip(FVector(-1.5f + (I % 3) * 1.6f, H - .2f, Z), 2.2f, FLinearColor(.5f, .95f, 1), 18, FVector(1, 0, 0), I % 3 == 1, true); }
}
void AStreet::Litter()
{
	auto* Bag = Mat("bag", TEXT("M_Plain")); Bag->SetVectorParameterValue("Color", FLinearColor(.015f, .015f, .018f)); Bag->SetScalarParameterValue("Rough", .25f); auto* Pa = Mat("paper", TEXT("M_Plain")); Pa->SetVectorParameterValue("Color", FLinearColor(.11f, .105f, .09f)); Pa->SetScalarParameterValue("Rough", .5f);
	for (int32 I = 0; I < 70; I++) { float S = R.FRand() < .5f ? -1 : 1, K = R.FRandRange(.5f, 1.1f), Z = R.FRandRange(-44, 6), X = S * R.FRandRange(4.1f, 4.9f); for (int32 J = 0; J < 4; J++) Dot(FVector(.5f, .36f, .44f) * K * R.FRandRange(.6f, 1), Bag, FVector(X + R.FRandRange(-.14f, .14f), .14f * K + J * .05f, Z + R.FRandRange(-.14f, .14f))); }
	for (int32 I = 0; I < 220; I++) Add("paper", Flat, Pa, FTransform(FRotator(0, R.FRandRange(0, 360), 0), G(R.FRandRange(-4.6f, 4.6f), .012f, R.FRandRange(-44, 6)), FVector(.13f, .18f, 1)), false, false); for (float Z : { -9.f, -24.f, -35.f }) Steam(FVector(R.FRandRange(-2, 2), .05f, Z), 1.5f, 18);
}
void AStreet::Steam(FVector At, float S, int32 N)
{
	auto* C = NewObject<UInstancedStaticMeshComponent>(this); C->SetStaticMesh(Flat); auto* M = Mat(FString::Printf(TEXT("steam%.1f"), S), TEXT("M_Steam")); M->SetScalarParameterValue("Size", S); C->SetMaterial(0, M); C->SetCollisionEnabled(ECollisionEnabled::NoCollision); C->SetCastShadow(false); C->SetBoundsScale(8); C->SetRelativeLocation(G(At)); Put(this, C); for (int32 I = 0; I < N; I++) C->AddInstance(FTransform(FVector(0, 0, I * .01f)));
}
void AStreet::Tick(float Dt)
{
	Super::Tick(Dt); T += Dt; float K = FMath::Fmod(T, 24.f); if (Screen) Screen->SetScalarParameterValue("Mix", FMath::SmoothStep(11.f, 12.f, K) - FMath::SmoothStep(23.f, 24.f, K));
	for (auto& F : Flicks) { float N = FMath::Sin(T * 31 + F.S) + FMath::Sin(T * 47 + F.S * 2) + FMath::Sin(T * 1.3f + F.S), On = N > 1.55f ? .12f : 1; F.L->SetIntensity(F.E * On); F.M->SetScalarParameterValue("Power", F.P * On); }
}
void AStreet::HighView(bool b, float Hz) { for (auto* C : Overhead) C->SetVisibility(!b); for (auto& S : Signs) { bool V = !b || S.Z < Hz - 9; S.Face->SetVisibility(V); S.Box->SetVisibility(V); } }
/** Concrete road barriers for the fight, across the open stretch. Returns where they stand, so the fight can make them solid. */
TArray<FVector> AStreet::Barriers()
{
	auto* C = Grime(TEXT("concrete"), FLinearColor(1.9f, 1.9f, 1.85f), 0, .8f, .8f); auto* Y = Glow(FLinearColor(1, .45f, .06f), 3); TArray<FVector> Out; for (FVector2D P : { FVector2D(-1.3f, -19), FVector2D(1.7f, -22.5f), FVector2D(-2.2f, -25), FVector2D(.3f, -28.6f), FVector2D(3.2f, -30), FVector2D(-3.1f, -32.6f), FVector2D(1.3f, -35.5f) })
	{ Box(FVector(2.5f, .3f, .56f), C, FVector(P.X, .15f, P.Y)); Box(FVector(2.5f, .5f, .34f), C, FVector(P.X, .52f, P.Y)); Box(FVector(2.5f, .3f, .22f), C, FVector(P.X, .89f, P.Y)); for (float S : { -1.1f, 1.1f }) Box(FVector(.09f, .07f, .24f), Y, FVector(P.X + S, 1.06f, P.Y)); Out.Add(FVector(-P.Y * 100, P.X * 100, 52)); } return Out;
}
void AStreet::Quality(int32 Q) { for (int32 I = 0; I < Lamps.Num(); I++) Lamps[I]->SetCastShadows(I < (Q == 1 ? 4 : Q == 2 ? 2 : 0)); }

// --- cameras, people, keys --------------------------------------------------------------------------------------------
AStreetMode::AStreetMode() { PrimaryActorTick.bCanEverTick = true; DefaultPawnClass = nullptr; HUDClass = AFightHud::StaticClass(); }
static UAnimSequence* Anim(const TCHAR* P) { return LoadObject<UAnimSequence>(nullptr, P); }
AActor* AStreetMode::Person(bool bF, FLinearColor Coat, FVector At, float Dir, bool bWalks, bool bUmb)
{
	auto* A = GetWorld()->SpawnActor<AActor>(); auto* Ro = NewObject<USceneComponent>(A); A->SetRootComponent(Ro); Ro->RegisterComponent(); auto* M = NewObject<USkeletalMeshComponent>(A); M->SetSkeletalMesh(LoadObject<USkeletalMesh>(nullptr, bF ? TEXT("/Game/Characters/Mannequins/Meshes/SKM_Quinn_Simple.SKM_Quinn_Simple") : TEXT("/Game/Characters/Mannequins/Meshes/SKM_Manny_Simple.SKM_Manny_Simple"))); M->SetRelativeRotation(FRotator(0, -90, 0)); M->SetCollisionEnabled(ECollisionEnabled::NoCollision); Put(A, M);
	auto* Mt = UMaterialInstanceDynamic::Create(Base(TEXT("M_Plain")), A); Mt->SetVectorParameterValue("Color", Coat); Mt->SetScalarParameterValue("Rough", .45f); for (int32 I = 0; I < M->GetNumMaterials(); I++) M->SetMaterial(I, Mt); M->SetAnimationMode(EAnimationMode::AnimationSingleNode); M->PlayAnimation(Anim(bWalks ? TEXT("/Game/Characters/Mannequins/Anims/Unarmed/Walk/MF_Unarmed_Walk_Fwd.MF_Unarmed_Walk_Fwd") : TEXT("/Game/Characters/Mannequins/Anims/Unarmed/MM_Idle.MM_Idle")), true); M->SetPosition(FMath::FRand()); A->SetActorLocationAndRotation(G(At), FRotator(0, Dir, 0));
	if (bUmb) { auto* P = NewObject<UProceduralMeshComponent>(A); Put(A, P); TArray<FVector> V, N; TArray<int32> I; for (int32 R2 = 0; R2 <= 4; R2++) for (int32 K = 0; K <= 8; K++) { float U = R2 / 4.f, W = K * TWO_PI / 8; V.Add(FVector(FMath::Cos(W) * U * 58, FMath::Sin(W) * U * 58, 212 - U * U * 24)); N.Add(FVector(FMath::Cos(W) * U * .7f, FMath::Sin(W) * U * .7f, 1).GetSafeNormal()); } for (int32 R2 = 0; R2 < 4; R2++) for (int32 K = 0; K < 8; K++) { int32 B = R2 * 9 + K; I.Append({ B, B + 9, B + 1, B + 1, B + 9, B + 10 }); } TArray<FVector2D> E; TArray<FLinearColor> C; TArray<FProcMeshTangent> Tg; P->CreateMeshSection_LinearColor(0, V, I, N, E, C, Tg, false); P->SetMaterial(0, Base(TEXT("M_Glass")));
		TArray<FVector> Sv, Sn; TArray<int32> Si; TubeMesh({ FVector(0, 0, 100), FVector(0, 0, 211) }, .7f, Sv, Si, Sn); for (int32 K = 0; K < 8; K++) { float W = K * TWO_PI / 8; TubeMesh({ FVector(0, 0, 211), FVector(FMath::Cos(W) * 29, FMath::Sin(W) * 29, 205.5f), FVector(FMath::Cos(W) * 58, FMath::Sin(W) * 58, 187.5f) }, .35f, Sv, Si, Sn); } P->CreateMeshSection_LinearColor(1, Sv, Si, Sn, E, C, Tg, false); P->SetMaterial(1, Mt); P->SetRelativeLocationAndRotation(FVector(14, 16, 0), FRotator(4, 0, 3)); }
	return A;
}
/** The MetaHuman, if he has been made (py/step3 to step6); otherwise the stand-in stays. */
void AStreetMode::Bring()
{
	UClass* C = LoadClass<AActor>(nullptr, TEXT("/Game/MetaHumans/Hero/BP_Hero.BP_Hero_C")); if (!C || FParse::Param(FCommandLine::Get(), TEXT("noman"))) return;
	Man = GetWorld()->SpawnActor<AActor>(C); if (!Man) return; Man->AttachToActor(Hero, FAttachmentTransformRules::KeepRelativeTransform); Man->SetActorRelativeLocation(FVector::ZeroVector); Man->SetActorRelativeRotation(FRotator(0, -90, 0)); Body->SetVisibility(false); Body->SetCastShadow(false);
	TInlineComponentArray<USceneComponent*> All(Man); for (auto* S : All) { S->SetMobility(EComponentMobility::Movable); auto* K = Cast<USkeletalMeshComponent>(S); UE_LOG(LogTemp, Display, TEXT("NEON part %s (%s) on %s, anim %s"), *S->GetName(), *S->GetClass()->GetName(), S->GetAttachParent() ? *S->GetAttachParent()->GetName() : TEXT("-"), K && K->GetAnimInstance() ? *K->GetAnimInstance()->GetClass()->GetName() : TEXT("-")); if (K && K->GetName() == TEXT("Face")) ManFace = K; if (K && K->GetName() == TEXT("Body")) ManBody = K; if (K) { K->SetCollisionEnabled(ECollisionEnabled::NoCollision); K->VisibilityBasedAnimTickOption = EVisibilityBasedAnimTickOption::AlwaysTickPoseAndRefreshBones; } }
	for (auto* S : All) if (auto* K = ::Cast<USkeletalMeshComponent>(S)) if (K != ManFace && K != ManBody) for (int32 I = 0; I < K->GetNumMaterials(); I++) { auto* D = K->CreateAndSetMaterialInstanceDynamic(I); TArray<FMaterialParameterInfo> Inf; TArray<FGuid> Id; D->GetAllVectorParameterInfo(Inf, Id); for (auto& X : Inf) { if (X.Name.ToString().Contains(TEXT("color"))) D->SetVectorParameterValue(X.Name, FLinearColor(.018f, .017f, .018f)); } }
	Talk = Anim(TEXT("/Game/Voice/Talk.Talk")); const TCHAR* Idle = TEXT("/MetaHumanCharacter/Optional/Animation/TemplateAnimations/Technical_Loops/Idle/mhc_mh001_fmn_b_idle.mhc_mh001_fmn_b_idle"); if (ManBody) ManBody->PlayAnimation(Anim(Idle), true);
	Voice = NewObject<UAudioComponent>(Man); Voice->bAutoActivate = false; Voice->bAllowSpatialization = false; Voice->SetSound(LoadObject<USoundWave>(nullptr, TEXT("/Game/Voice/line.line"))); Put(Man, Voice); Say(0);
}
void AStreetMode::Say(float From) { if (!ManFace || !Talk) return; TalkT = From; ManFace->PlayAnimation(Talk, false); ManFace->SetPosition(From, false); if (Voice) Voice->Play(From); }
FVector AStreetMode::Eyes() const { return ManFace && ManFace->DoesSocketExist("FACIAL_C_FacialRoot") ? ManFace->GetSocketLocation("FACIAL_C_FacialRoot") : Hero->GetActorLocation() + FVector(8, 0, 170); }
void AStreetMode::BeginPlay()
{
	Super::BeginPlay(); auto* W = GetWorld(); St = W->SpawnActor<AStreet>(); St->Build(); const TCHAR* Cmd = FCommandLine::Get(); bShots = FParse::Param(Cmd, TEXT("shots")); bPerf = FParse::Param(Cmd, TEXT("perf")); bFilm = FParse::Param(Cmd, TEXT("film")); bAuto = bShots || bPerf || bFilm;
	auto* Holder = W->SpawnActor<AActor>(); auto* Ro = NewObject<USceneComponent>(Holder); Holder->SetRootComponent(Ro); Ro->RegisterComponent();
	auto* Fog = NewObject<UExponentialHeightFogComponent>(Holder); Put(Holder, Fog); Fog->SetFogDensity(.095f); Fog->SetFogHeightFalloff(.02f); Fog->SetFogInscatteringColor(FLinearColor(.004f, .012f, .014f)); Fog->SetVolumetricFog(true); Fog->SetVolumetricFogScatteringDistribution(.45f); Fog->SetVolumetricFogAlbedo(FColor(200, 225, 225)); Fog->SetVolumetricFogExtinctionScale(1); Fog->SetVolumetricFogDistance(8000);
	auto* Sky = NewObject<USkyLightComponent>(Holder); Sky->SourceType = SLS_SpecifiedCubemap; Sky->SetCubemap(LoadObject<UTextureCube>(nullptr, TEXT("/Engine/EngineResources/GrayTextureCube.GrayTextureCube"))); Sky->SetMobility(EComponentMobility::Movable); Sky->SetLightColor(FLinearColor(.35f, .6f, .66f)); Sky->SetIntensity(.12f); Sky->SetVolumetricScatteringIntensity(.3f); Put(Holder, Sky);
	Post = NewObject<UPostProcessComponent>(Holder); Post->bUnbound = true; auto& P = Post->Settings; P.bOverride_AutoExposureMethod = true; P.AutoExposureMethod = AEM_Manual; P.bOverride_AutoExposureApplyPhysicalCameraExposure = true; P.AutoExposureApplyPhysicalCameraExposure = false; P.bOverride_AutoExposureBias = true; P.AutoExposureBias = 1.5f; P.bOverride_BloomIntensity = true; P.BloomIntensity = .6f; P.bOverride_VignetteIntensity = true; P.VignetteIntensity = .55f; P.bOverride_SceneFringeIntensity = true; P.SceneFringeIntensity = .8f; P.bOverride_FilmGrainIntensity = true; P.FilmGrainIntensity = .35f;
	P.bOverride_ColorGainShadows = true; P.ColorGainShadows = FVector4(.86f, 1.02f, 1.07f, 1); P.bOverride_ColorContrast = true; P.ColorContrast = FVector4(1, 1, 1, 1.08f); P.bOverride_LumenFinalGatherQuality = true; P.LumenFinalGatherQuality = 1; P.bOverride_MotionBlurAmount = true; P.MotionBlurAmount = 0; P.bOverride_LumenReflectionQuality = true; P.LumenReflectionQuality = 1; Put(Holder, Post);
	Fill = NewObject<USpotLightComponent>(Holder); Fill->SetIntensityUnits(ELightUnits::Candelas); Fill->SetIntensity(140); Fill->SetLightColor(FLinearColor(.72f, .9f, .95f)); Fill->SetAttenuationRadius(1600); Fill->SetOuterConeAngle(40); Fill->SetInnerConeAngle(5); Fill->SetVolumetricScatteringIntensity(0); Fill->SetSpecularScale(.25f); Fill->SetCastShadows(true); Fill->SetWorldRotation(FRotator(-90, 0, 0)); Put(Holder, Fill);
	// portrait lights, only for the close-ups: a soft cold key like the big screen's, and a warm-pink edge from the signs
	auto Soft = [&](FLinearColor C, float Sz) { auto* L = NewObject<URectLightComponent>(Holder); L->SetIntensityUnits(ELightUnits::Candelas); L->SetLightColor(C); L->SetSourceWidth(Sz); L->SetSourceHeight(Sz * 1.3f); L->SetBarnDoorLength(0); L->SetAttenuationRadius(450); L->SetVolumetricScatteringIntensity(0); L->SetCastShadows(true); Put(Holder, L); return L; };
	Key = Soft(FLinearColor(.66f, .9f, 1), 70); Key->SetIntensity(1.5f); Rim = Soft(FLinearColor(1, .22f, .42f), 40); Rim->SetIntensity(4);
	Rain = NewObject<UInstancedStaticMeshComponent>(Holder); Rain->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Plane.Plane"))); Rain->SetMaterial(0, Base(TEXT("M_Rain"))); Rain->SetCastShadow(false); Rain->SetCollisionEnabled(ECollisionEnabled::NoCollision); Rain->SetBoundsScale(200); Put(Holder, Rain); TArray<FTransform> X; for (int32 I = 0; I < 5000; I++) X.Add(FTransform(FVector(I * .1f, 0, 200))); Rain->AddInstances(X, false);
	Hero = Person(false, FLinearColor(.12f, .075f, .045f), FVector(-.3f, 0, 1.5f), 0, false, false); Body = Hero->FindComponentByClass<USkeletalMeshComponent>(); Orb = W->SpawnActor<AOrb>(); FRandomStream R(11); const FLinearColor Coats[] = { { .06f,.07f,.08f }, { .12f,.1f,.08f }, { .05f,.08f,.09f }, { .16f,.13f,.09f }, { .1f,.05f,.05f } };
	for (int32 I = 0; I < 20; I++) { bool bF = R.FRand() < .45f; if (I < 5) { const FVector2f S[] = { { -1, 2.5f }, { 1, .5f }, { -1, -4.5f }, { 1, -7 }, { -1, -12 } }; People.Add({ Person(bF, Coats[R.RandRange(0, 4)], FVector(S[I].X * 4.37f, 0, S[I].Y + .3f), S[I].X > 0 ? -90 : 90, false, false), 0, 0 }); continue; }
		float L = R.FRandRange(-2.3f, 2.3f); if (FMath::Abs(L) < .7f) L += 1.2f * FMath::Sign(L); float D = R.FRand() < .55f ? -1.f : 1.f; bool bStill = R.FRand() < .3f; if (bStill) L = FMath::Sign(L) * 2.35f; People.Add({ Person(bF, Coats[R.RandRange(0, 4)], FVector(L, 0, R.FRandRange(-20, -2.5f)), bStill ? (L > 0 ? 90.f : -90.f) : D < 0 ? 0.f : 180.f, !bStill, I % 2 == 0 || I == 13 || I == 9), bStill ? 0.f : (float)R.FRandRange(.8f, 1.25f), (float)D }); }
	Cam = W->SpawnActor<ACameraActor>(); Cam->GetCameraComponent()->bConstrainAspectRatio = false; if (auto* PC = W->GetFirstPlayerController()) { PC->SetViewTarget(Cam); PC->SetShowMouseCursor(!bAuto); } GEngine->Exec(W, TEXT("DisableAllScreenMessages")); GEngine->Exec(W, TEXT("t.MaxFPS 0")); GEngine->Exec(W, TEXT("r.VSync 0")); SetQ(1);
	if (bShots) { FString O; if (!FParse::Value(Cmd, TEXT("only="), O, false)) O = "high,street,over,orb,face,hero,wide"; O.ParseIntoArray(Plan, TEXT(",")); } if (bPerf) for (int32 Qn : { 1, 2, 3 }) for (const TCHAR* M : { TEXT("high"), TEXT("street"), TEXT("over"), TEXT("face") }) { PerfQ.Add(Qn); PerfM.Add(M); }
	Bring(); Look(1, true);
	if (FParse::Param(Cmd, TEXT("fight"))) { bAuto = bShots = bPerf = bFilm = false; St->HighView(false, 0); Fill->SetVisibility(false); Key->SetVisibility(false); Rim->SetVisibility(false); Fight = W->SpawnActor<AFight>(); Fight->Begin(this); }
}
void AStreetMode::SetQ(int32 N)
{
	Q = N; auto E = [&](const FString& S) { GEngine->Exec(GetWorld(), *S); }; E(FString::Printf(TEXT("scalability %d"), N == 1 ? 3 : N == 2 ? 2 : 1)); E(FString::Printf(TEXT("r.ScreenPercentage %d"), N == 1 ? 100 : N == 2 ? 67 : 50)); E(TEXT("t.MaxFPS 0")); E(TEXT("r.VolumetricFog 1")); if (N == 1) { E(TEXT("r.VolumetricFog.GridPixelSize 8")); E(TEXT("r.VolumetricFog.GridSizeZ 128")); } St->Quality(N);
}
void AStreetMode::Look(float Dt, bool bSnapIt)
{
	FVector H = Hero->GetActorLocation(), At, To; float Fov = 40, Dof = 0; St->HighView(Mode == "high", -H.X / 100); Fill->SetVisibility(Mode == "high"); Fill->SetWorldLocation(H + G(0, 9, 2.5f)); Post->Settings.AutoExposureBias = Mode == "high" ? 2.2f : 1.5f; Orb->Lamp = Mode == "high" ? 2 : .6f; const bool Close = Mode == "talk" && (Shot == "face" || Shot == "hero"); if (Close) Post->Settings.AutoExposureBias = .25f; Key->SetVisibility(Close); Rim->SetVisibility(Close); if (Close) { FVector E = Eyes(), K1 = E + G(-.85f, .55f, -.85f), K2 = E + G(.7f, .35f, .7f); Key->SetWorldLocationAndRotation(K1, (E - K1).Rotation()); Rim->SetWorldLocationAndRotation(K2, (E - K2).Rotation()); } Orb->bSnap = Mode == "talk";
	FVector Os = H + G(-.44f, 1.72f, .18f); FVector Ol = H + G(0, 1.4f, -9);
	if (Mode == "high") { At = G(0, 8.8f, 7.6f); To = G(0, .6f, -1); } else if (Mode == "street") { At = G(.55f, 1.62f, 2.5f); To = G(.35f, 2.35f, -6); Fov = 50; }
	else { bSnapIt = true; Os = H + G(-.42f, 1.80f, .05f); FVector O = Os - H; Ol = H + G(0, 1.6f, 0);
		if (Shot == "over") { At = G(.10f, 1.5f, 1.45f); To = G(-.08f, 2, -3); Fov = 42; Dof = 160; Ol = H + At + G(-.25f, .1f, 0); } else if (Shot == "orb") { At = O + G(.14f, -.02f, .60f); To = O + G(.05f, -.02f, 0); Fov = 38; Dof = 52; Ol = H + At; } else if (Shot == "face") { FVector E = Hero->GetActorRotation().UnrotateVector(Eyes() - H); E.Y = 0; At = E + G(-.17f, .035f, -.64f); To = E + G(.02f, .035f, 0); Fov = 33; Dof = 62; } else if (Shot == "hero") { At = G(-.62f, 1.66f, -.98f); To = G(.1f, 1.57f, .1f); Fov = 32; Dof = 110; } else { At = G(-1.9f, .45f, 2.6f); To = G(.5f, 2.3f, -3); Fov = 62; } }
	Orb->Spot = Os; Orb->LookAt = Ol; At += H; To += H; FQuat Qt = (To - At).Rotation().Quaternion(); float K = bSnapIt ? 1 : 1 - FMath::Exp(-Dt * 7); Cam->SetActorLocationAndRotation(FMath::Lerp(Cam->GetActorLocation(), At, K), FQuat::Slerp(Cam->GetActorQuat(), Qt, K)); auto* C = Cam->GetCameraComponent(); C->SetFieldOfView(FMath::RadiansToDegrees(2 * FMath::Atan(FMath::Tan(FMath::DegreesToRadians(Fov / 2)) * 16 / 9)));
	auto& P = C->PostProcessSettings; P.bOverride_DepthOfFieldFocalDistance = P.bOverride_DepthOfFieldFstop = Dof > 0; P.DepthOfFieldFocalDistance = Dof; P.DepthOfFieldFstop = 2.2f;
}
void AStreetMode::Tick(float Dt)
{
	Super::Tick(Dt); T += Dt; for (auto& P : People) if (P.Speed > 0) { FVector L = P.A->GetActorLocation(); L.X -= P.Dir * P.Speed * Dt * 100; if (L.X > 2300 || L.X < -550) { P.Dir = -P.Dir; P.A->AddActorWorldRotation(FRotator(0, 180, 0)); L.X = FMath::Clamp(L.X, -550.0, 2300.0); } P.A->SetActorLocation(L); }
	if (Fight) return; auto* PC = GetWorld()->GetFirstPlayerController(); if (!bAuto && PC)
	{
		FVector Go(PC->IsInputKeyDown(EKeys::W) - PC->IsInputKeyDown(EKeys::S), PC->IsInputKeyDown(EKeys::D) - PC->IsInputKeyDown(EKeys::A), 0); if (Mode == "talk") Go = FVector::ZeroVector; bool b = !Go.IsNearlyZero(); if (b != bWalk) { bWalk = b; Body->PlayAnimation(Anim(b ? TEXT("/Game/Characters/Mannequins/Anims/Unarmed/Jog/MF_Unarmed_Jog_Fwd.MF_Unarmed_Jog_Fwd") : TEXT("/Game/Characters/Mannequins/Anims/Unarmed/MM_Idle.MM_Idle")), true); }
		if (b) { FVector L = Hero->GetActorLocation() + Go.GetSafeNormal() * 410 * Dt; L.Y = FMath::Clamp(L.Y, -290.0, 290.0); L.X = FMath::Clamp(L.X, -600.0, 4200.0); Hero->SetActorLocation(L); Hero->SetActorRotation(FMath::RInterpTo(Hero->GetActorRotation(), Go.Rotation(), Dt, 12)); }
		if (PC->WasInputKeyJustPressed(EKeys::Tab)) Mode = Mode == "high" ? "street" : "high"; if (PC->WasInputKeyJustPressed(EKeys::E)) { const TArray<FString> S = { "over", "orb", "face", "hero", "wide" }; if (Mode != "talk") { Mode = "talk"; Shot = "over"; Hero->SetActorRotation(FRotator::ZeroRotator); } else if (Shot == "wide") Mode = "street"; else Shot = S[S.Find(Shot) + 1]; if (Shot == "face" && Mode == "talk") Say(0); }
		if (PC->WasInputKeyJustPressed(EKeys::F1)) SetQ(1); if (PC->WasInputKeyJustPressed(EKeys::F2)) SetQ(2); if (PC->WasInputKeyJustPressed(EKeys::F3)) SetQ(3); if (PC->WasInputKeyJustPressed(EKeys::Escape)) FPlatformMisc::RequestExit(false);
	}
	if (bFilm) { Film(Dt); Look(Dt, false); return; } Look(Dt, false); if (bAuto) Auto(Dt);
}
void AStreetMode::Auto(float Dt)
{
	StepT += Dt; auto Aim = [&](const FString& M) { if (M.StartsWith(TEXT("t"))) { Mode = "talk"; Shot = "face"; if (ManFace) { if (!ManFace->bPauseAnims) { ManFace->SetPosition(FCString::Atof(*M.Mid(1)), false); ManFace->SetPlayRate(0); } } return; } bool b = M == "high" || M == "street"; Mode = b ? M : FString("talk"); if (!b) Shot = M; };
	if (bShots) { if (Step >= Plan.Num()) { if (StepT > 1.5f) FPlatformMisc::RequestExit(false); return; } Aim(Plan[Step]); float Wait = Step ? 2.5f : 9.f; if (StepT > Wait && !bAsked) { bAsked = true; FString F = FPaths::ConvertRelativePathToFull(FPaths::ProjectDir()) + "shots/" + Plan[Step] + ".png"; FScreenshotRequest::RequestScreenshot(F, false, false); UE_LOG(LogTemp, Display, TEXT("NEON shot %s"), *F); } if (StepT > Wait + .4f) { Step++; StepT = 0; bAsked = false; } return; }
	if (Step >= PerfM.Num()) { FPlatformMisc::RequestExit(false); return; } if (StepT - Dt <= 0) { SetQ(PerfQ[Step]); Aim(PerfM[Step]); } float Warm = Step ? 2.5f : 10.f; if (StepT < Warm) { Frames = 0; Gpu = Worst = 0; T0 = FPlatformTime::Seconds(); return; } Frames++; Worst = FMath::Max(Worst, (double)Dt * 1000); Gpu += FPlatformTime::ToMilliseconds(RHIGetGPUFrameCycles());
	double El = FPlatformTime::Seconds() - T0; if (El > 3) { FVector2D V; GEngine->GameViewport->GetViewportSize(V); UE_LOG(LogTemp, Display, TEXT("NEON PERF q=%d %-6s %dx%d fps %.0f gpu %.2f ms worst frame %.1f ms"), PerfQ[Step], *PerfM[Step], (int32)V.X, (int32)V.Y, Frames / El, Gpu / Frames, Worst); Step++; StepT = 0; }
}
/** Every frame of the spoken line to shots/film/, at a fixed 30 a second (run with -benchmark -fps=30); film.sh joins them with the sound. */
void AStreetMode::Film(float Dt)
{
	FilmT += Dt; const float L = FilmT - 8; Mode = "talk"; Shot = L < 6.4f ? "face" : L < 9.9f ? "hero" : L < 16.1f ? "face" : "orb"; if (L < 0) { if (ManFace) ManFace->SetPosition(0, false); return; } if (FilmN == 0) { if (ManFace && Talk) ManFace->PlayAnimation(Talk, false); } Orb->Mood = L > 17 ? "angry" : "contempt";
	if (L > 18.6f) { UE_LOG(LogTemp, Display, TEXT("NEON film %d frames"), FilmN); FPlatformMisc::RequestExit(false); return; }
	FScreenshotRequest::RequestScreenshot(FPaths::ConvertRelativePathToFull(FPaths::ProjectDir()) + FString::Printf(TEXT("shots/film/%04d.png"), FilmN++), false, false);
}
