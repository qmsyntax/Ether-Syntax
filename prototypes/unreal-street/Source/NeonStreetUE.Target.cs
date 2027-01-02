using UnrealBuildTool;
public class NeonStreetUETarget : TargetRules { public NeonStreetUETarget(TargetInfo T) : base(T) { Type = TargetType.Game; DefaultBuildSettings = BuildSettingsVersion.V6; IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_7; ExtraModuleNames.Add("NeonStreetUE"); } }
