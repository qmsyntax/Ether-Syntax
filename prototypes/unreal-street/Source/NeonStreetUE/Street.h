#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/Actor.h"
#include "Street.generated.h"
class USpotLightComponent; class ACameraActor; class UStaticMeshComponent; class UPrimitiveComponent; class UInstancedStaticMeshComponent; class UStaticMesh; class UMaterialInterface; class UMaterialInstanceDynamic; class UProceduralMeshComponent; class ULightComponent; class URectLightComponent; class UPointLightComponent; class USkeletalMeshComponent; class UCameraComponent; class UPostProcessComponent; class UTexture2D;

/** Him: the broken ball with the dot-matrix face. */
UCLASS() class AOrb : public AActor
{
	GENERATED_BODY()
public:
	AOrb(); virtual void BeginPlay() override; virtual void Tick(float Dt) override;
	FName Mood = "contempt"; FVector Spot = FVector::ZeroVector; FVector LookAt = FVector::ZeroVector; float Lamp = 0.6f; bool bSnap = false;
private:
	void Face(float Dt);
	UPROPERTY() UProceduralMeshComponent* Shell; UPROPERTY() UProceduralMeshComponent* Wires; UPROPERTY() URectLightComponent* Light; UPROPERTY() UTexture2D* Dots; UPROPERTY() TArray<UStaticMeshComponent*> Bits;
	TArray<FVector> BitAt; float Now[8] = { .42f,.3f,.28f,.22f,.1f,.3f,1.f,0.f }; float T = 0, Blink = 2; TArray<FColor> Px;
};

/** The street itself. Built in code in metres with the Godot street's axes, converted at the edge. */
UCLASS() class AStreet : public AActor
{
	GENERATED_BODY()
public:
	AStreet(); void Build(); virtual void Tick(float Dt) override; void HighView(bool bHigh, float HeroZ); TArray<FVector> Barriers(); void Quality(int32 Q);
	struct FSign { float Z; UPrimitiveComponent* Face; UPrimitiveComponent* Box; }; TArray<FSign> Signs;
	UPROPERTY() TArray<UPointLightComponent*> Lamps; UPROPERTY() TArray<UPrimitiveComponent*> Overhead;
private:
	FRandomStream R; UPROPERTY() TMap<FString, UInstancedStaticMeshComponent*> Many; UPROPERTY() TMap<FString, UMaterialInstanceDynamic*> Mats; UPROPERTY() UStaticMesh* Cube; UPROPERTY() UStaticMesh* Ball; UPROPERTY() UStaticMesh* Tube; UPROPERTY() UStaticMesh* Flat; UPROPERTY() UMaterialInstanceDynamic* Screen;
	struct FFlick { ULightComponent* L; UMaterialInstanceDynamic* M; float E; float P; float S; }; TArray<FFlick> Flicks; float T = 0;
	UMaterialInstanceDynamic* Mat(const FString& Key, const TCHAR* Base); UMaterialInstanceDynamic* Grime(const TCHAR* Tex, FLinearColor Tint = FLinearColor::White, float Metal = 0, float Wet = .5f, float Scale = .35f); UMaterialInstanceDynamic* Front(const FString& Tex); UMaterialInstanceDynamic* Glow(FLinearColor C, float P); UMaterialInstanceDynamic* Pic(const FString& Tex, float Power, float Albedo, bool bOwn = false);
	void Add(const FString& Key, UStaticMesh* M, UMaterialInterface* Mt, const FTransform& X, bool bOver = false, bool bShadow = true); void Box(FVector Size, UMaterialInterface* M, FVector At, FRotator Rot = FRotator::ZeroRotator, bool bOver = false); void Cyl(float Rad, float H, UMaterialInterface* M, FVector At, FVector Axis, bool bOver = false, bool bShadow = true); void Dot(FVector Size, UMaterialInterface* M, FVector At, bool bShadow = true);
	UStaticMeshComponent* Quad(FVector2D Size, UMaterialInterface* M, FVector At, FVector Facing, bool bShadow = false);
	URectLightComponent* Rect(FLinearColor C, float Cd, float Range, FVector At, FVector Dir, FVector2D Size, float Fog = 1, bool bShadow = false); UPointLightComponent* Omni(FLinearColor C, float Cd, float Range, FVector At, float Fog = 1, bool bShadow = false);
	void Wall(float Side, float From = 5, int32 Count = 13); void Behind(); void FarEnd(); void Stalls(); void SignsUp(); void Cables(); void Litter(); void Strip(FVector At, float Len, FLinearColor C, float E, FVector Along, bool bFlick, bool bOver); void Steam(FVector At, float Size, int32 N);
	void Rope(TArray<FVector> P, float Rad, UMaterialInterface* M, bool bOver);
};

/** Cameras, people, keys, pictures and measuring. */
UCLASS() class AStreetMode : public AGameModeBase
{
	GENERATED_BODY()
public:
	AStreetMode(); virtual void BeginPlay() override; virtual void Tick(float Dt) override;
private:
	friend class AFight; UPROPERTY() class AFight* Fight = nullptr;
	struct FPerson { AActor* A; float Speed; float Dir; }; TArray<FPerson> People;
	UPROPERTY() AStreet* St; UPROPERTY() AOrb* Orb; UPROPERTY() AActor* Hero; UPROPERTY() USkeletalMeshComponent* Body; UPROPERTY() ACameraActor* Cam; UPROPERTY() UPostProcessComponent* Post; UPROPERTY() USpotLightComponent* Fill; UPROPERTY() URectLightComponent* Key; UPROPERTY() URectLightComponent* Rim; UPROPERTY() UInstancedStaticMeshComponent* Rain; UPROPERTY() AActor* Man = nullptr; UPROPERTY() USkeletalMeshComponent* ManFace = nullptr; UPROPERTY() USkeletalMeshComponent* ManBody = nullptr; UPROPERTY() class UAudioComponent* Voice = nullptr; UPROPERTY() class UAnimSequence* Talk = nullptr; float TalkT = -1;
	FString Mode = "high", Shot = "over"; int32 Q = 1; bool bAuto = false, bWalk = false; float T = 0; int32 Step = 0; float StepT = 0; TArray<FString> Plan; TArray<FString> PerfM; TArray<int32> PerfQ; bool bShots = false, bPerf = false; double Gpu = 0; int32 Frames = 0; double Worst = 0; double T0 = 0; bool bAsked = false;
	AActor* Person(bool bFemale, FLinearColor Coat, FVector At, float Dir, bool bWalks, bool bUmbrella); void Look(float Dt, bool bSnapIt); void Bring(); void Film(float Dt); bool bFilm = false; float FilmT = 0; int32 FilmN = 0; void Say(float From); FVector Eyes() const; void SetQ(int32 N); void Auto(float Dt);
};
