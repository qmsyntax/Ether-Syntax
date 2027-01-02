#pragma once
#include "CoreMinimal.h"
#include "Animation/AnimInstance.h"
#include "Animation/PoseSnapshot.h"
#include "GameFramework/Character.h"
#include "GameFramework/HUD.h"
#include "Fight.generated.h"
class AStreetMode; class AOrb; class AStreet; class UAnimSequence; class UStaticMeshComponent; class USkeletalMeshComponent; class UMaterialInstanceDynamic; class UPointLightComponent; class UInstancedStaticMeshComponent; class UMaterialInterface; class UStaticMesh;

/** One way of carrying yourself: standing, and eight directions of walking and jogging. */
USTRUCT() struct FGait { GENERATED_BODY() UPROPERTY() UAnimSequence* Idle = nullptr; UPROPERTY() TArray<UAnimSequence*> Walk; UPROPERTY() TArray<UAnimSequence*> Jog; float WalkV = 150, JogV = 400; void Load(const TCHAR* Dir, const TCHAR* IdleName, const TCHAR* Prefix); };

/** What a body is asked to do this frame. Plain data, copied to the animation worker. */
struct FAsk { const FGait* G = nullptr; FVector2f Vel = FVector2f::ZeroVector; float Phase = 0, IdleT = 0, Pitch = 0, Yaw = 0; const UAnimSequence* Shot = nullptr; float ShotT = 0, ShotW = 0; bool bUpper = false; const UAnimSequence* Extra = nullptr; float ExtraT = 0, ExtraW = 0; float SnapW = 0; bool bGrip = false; FTransform Grip; FVector Reach = FVector::ZeroVector; };

/** Moves a body without any editor graph: blends the clips, bends the spine to the aim, and eases out of a ragdoll. */
UCLASS(Transient) class UFightAnim : public UAnimInstance
{
	GENERATED_BODY()
public:
	FAsk Ask; FPoseSnapshot Snap; UPROPERTY() USkeletalMeshComponent* Follow = nullptr; UPROPERTY() UAnimSequence* Face = nullptr;
	void Move(const FGait& G, FVector2f LocalVel, float Pitch, float Dt); void Play(UAnimSequence* S, float From, float Rate, bool bUpper, float Out = .2f); void Nudge(UAnimSequence* S, float W = 1);
	bool Playing() const { return Ask.Shot && Ask.ShotW > .5f; }
protected:
	virtual FAnimInstanceProxy* CreateAnimInstanceProxy() override;
private:
	float Rate = 1, Out = .2f; UPROPERTY() UAnimSequence* ShotKeep = nullptr; UPROPERTY() UAnimSequence* ExtraKeep = nullptr;
};

UENUM() enum class EWho : uint8 { Hero, Guard, Bruiser };
/** Anyone who walks: him, a rifleman or a bruiser. */
UCLASS() class AFighter : public ACharacter
{
	GENERATED_BODY()
public:
	AFighter(); void Dress(EWho W, UMaterialInterface* Plain, UMaterialInterface* Glow); void Limp(FVector Vel, bool bWeightless); void Stand(); void Weight(bool bOn); FVector Heart() const; bool Up() const { return Hp > 0 && !bLimp; } UStaticMeshComponent* Part(const TCHAR* Bone, const TCHAR* Mesh, FVector At, FVector Size, FRotator Turn, UMaterialInterface* M);
	EWho Who = EWho::Guard; float Hp = 100, MaxHp = 100, HurtT = 9, LimpT = 0, FloatT = 0, StandT = 0, DeadT = 0, SlamT = 0; bool bLimp = false, bShield = false; FVector LastV = FVector::ZeroVector;
	float AimT = -1, CoolT = 1, MoveT = 0, WindT = -1, StunT = 0; int32 Burst = 0; int32 Spot = -1; bool bStruck = false; FVector AimAt = FVector::ZeroVector;
	UPROPERTY() UFightAnim* An = nullptr; UPROPERTY() UStaticMeshComponent* Gun = nullptr; UPROPERTY() UStaticMeshComponent* Laser = nullptr; UPROPERTY() UMaterialInstanceDynamic* Visor = nullptr; UPROPERTY() UStaticMeshComponent* Bubble = nullptr; UPROPERTY() UMaterialInstanceDynamic* BubbleM = nullptr; UPROPERTY() UMaterialInstanceDynamic* LaserM = nullptr;
};

/** The keys, whoever is pressing them. */
struct FPad { FVector2D Move = FVector2D::ZeroVector, Look = FVector2D::ZeroVector; bool bFire = false, bAim = false, bSprint = false, bReload = false, bShove = false, bFloat = false, bDodge = false, bSwap = false, bAgain = false; };

UCLASS() class AFightEye : public AActor { GENERATED_BODY() public: AFightEye(); virtual void Tick(float Dt) override; UPROPERTY() class AFight* F = nullptr; };

UCLASS() class AFight : public AActor
{
	GENERATED_BODY()
public:
	AFight(); void Begin(AStreetMode* M); virtual void Tick(float Dt) override; void Eye(float Dt);
	UPROPERTY() AStreetMode* Mo; UPROPERTY() AFighter* Him; UPROPERTY() TArray<AFighter*> Foes; UPROPERTY() AActor* Drone = nullptr; float DroneHp = 0, DroneMax = 90, DroneHurtT = 9;
	float Hp = 100, SinceHurt = 9, HitT = 9, ShoveCd = 0, FloatCd = 0, Spread = 0, EndT = 0, T = 0, SayT = 0, Red = 0, WaveT = 0; int32 Ammo = 12, Wave = 0, Shots = 0, Hits = 0, Kills = 0, Slams = 0, Dodges = 0; bool bHeadHit = false, bKillHit = false, bFirst = false, bOver = false, bWon = false, bHelp = true, bAim = false; float ReloadT = -1, ViewW = 0, AimW = 0, InFirst = 0, InThird = 0; FString Line; FVector CamAt, CamDir; static constexpr float ShoveMax = 4, FloatMax = 6;
	void Say(const TCHAR* S, const TCHAR* Mood = TEXT("contempt"), float Len = 3.4f);
private:
	struct FBolt { FVector P, V; float Life; int32 I; }; TArray<FBolt> Bolts; struct FSpark { FVector P, V; float Life, Max, Size; bool bBlue, bUp; }; TArray<FSpark> Sparks; struct FFade { UStaticMeshComponent* C; UMaterialInstanceDynamic* M; float T, Max, P0; FVector S0, S1; }; TArray<FFade> Fades; struct FBlock { FVector At, Half; }; TArray<FBlock> Blocks; TArray<FVector> Spots;
	UPROPERTY() TArray<UObject*> Keep; UPROPERTY() TArray<UStaticMeshComponent*> BoltC; UPROPERTY() TArray<UPointLightComponent*> BoltL; UPROPERTY() UInstancedStaticMeshComponent* SparkR; UPROPERTY() UInstancedStaticMeshComponent* SparkB; UPROPERTY() UPointLightComponent* Flash; UPROPERTY() UPointLightComponent* Pulse; UPROPERTY() UStaticMeshComponent* FlashC; UPROPERTY() USkeletalMeshComponent* HimBody; UPROPERTY() UFightAnim* HimAn; UPROPERTY() UStaticMeshComponent* Pistol; UPROPERTY() UStaticMeshComponent* Ring = nullptr; UPROPERTY() TMap<FName, class USoundWave*> Snd; UPROPERTY() TMap<FName, UAnimSequence*> Clip; UPROPERTY() TArray<UStaticMeshComponent*> Beams;
	UPROPERTY() UMaterialInterface* GlowB; UPROPERTY() UMaterialInterface* PlainB; UPROPERTY() UMaterialInterface* WaveB; UPROPERTY() FGait GPistol; UPROPERTY() FGait GRifle; UPROPERTY() FGait GBare;
	FRandomStream R; float Yaw = 0, Pitch = 0, FireT = 0, DodgeT = 9, DodgeCd = 0, Trauma = 0, Kick = 0, KickV = 0, StepT = 0, FlashT = 0, PulseT = 0, Bob = 0, SlowT = 0, Roll = 0; FVector DodgeDir = FVector::ForwardVector; FVector2D Sway = FVector2D::ZeroVector; int32 Settle = 0; float NameT = 3; bool bNamed = false; float SwYaw = 0, SwPitch = 0; FTransform GunIn; bool bGunIn = false; FVector EyeAt = FVector::ZeroVector;
	bool bBot = false, bKeys = false, bFilm = false, bPerf = false, bStill = false, bShotsDone = false; float BotT = 0, BotSide = 1, BotSwap = 0; int32 KeyStep = 0; float KeyT = 0; FVector KeyFrom; int32 KeyN = 0, KeyFail = 0; float FilmT = 0; int32 FilmN = 0; TArray<FString> Pics; int32 PicI = 0; int32 PerfI = 0, PerfN = 0; float PerfT = 0; double PerfGpu = 0, PerfWorst = 0, PerfT0 = 0; double RealT = 0;
	FPad Read(float Dt); FPad Bot(float Dt); void Keys(float Dt); void Film(float Dt); void Clothes(bool b); void Perf(float Dt);
	void Solid(FVector At, FVector Size); void Start(); void NextWave(); AFighter* Foe(EWho W, FVector At); void Guard(AFighter* A, float Dt, int32& Busy); void Bruiser(AFighter* A, float Dt); void Body(AFighter* A, float Dt); void DroneTick(float Dt); FVector Way(AFighter* A, FVector To); bool Sees(FVector A, FVector B) const;
	void Player(float Dt, const FPad& P); void Fire(); void Shove(); void Unweight(); void Hurt(float D, FVector From); void Damage(AFighter* A, float D, FVector Push, bool bHead, bool bPower); void HurtDrone(float D); void HitMark(bool bHead, bool bKill); AFighter* Under(float Cone, float Range) const;
	void Sound(FName N, FVector At, float Vol = 1, float Pitch = 1); void Burst(FVector At, FVector Dir, int32 N, float V, bool bBlue, float Size = 1.2f, bool bUp = false); void Fade(const TCHAR* Mesh, UMaterialInterface* B, FTransform X, FVector S1, FLinearColor C, float P, float Len); void Streak(FVector A, FVector B, FLinearColor C, float W, float Len); void Fx(float Dt); UStaticMeshComponent* Mesh(const TCHAR* N, UMaterialInterface* M); UMaterialInstanceDynamic* Tint(UMaterialInterface* B, FLinearColor C, float P);
	FVector Aim() const { return FRotator(Pitch, Yaw, 0).Vector(); } FVector Muzzle() const; friend class AFightHud;
};

UCLASS() class AFightHud : public AHUD { GENERATED_BODY() public: virtual void DrawHUD() override; UPROPERTY() AFight* F = nullptr; private: void Txt(const FString& S, float X, float Y, float Size, FLinearColor C, int32 Mid = 0, bool bBold = false); void Bar(float X, float Y, float W, float H, float V, FLinearColor C); };
