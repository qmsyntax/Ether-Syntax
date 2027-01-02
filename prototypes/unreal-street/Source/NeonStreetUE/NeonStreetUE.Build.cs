using UnrealBuildTool;
public class NeonStreetUE : ModuleRules { public NeonStreetUE(ReadOnlyTargetRules T) : base(T) { PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs; PublicDependencyModuleNames.AddRange(new string[] { "Core", "CoreUObject", "Engine", "InputCore", "ProceduralMeshComponent", "RHI", "RenderCore", "PhysicsCore", "AnimationCore", "Slate", "SlateCore" }); } }
