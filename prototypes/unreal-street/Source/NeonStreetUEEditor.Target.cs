using UnrealBuildTool;
public class NeonStreetUEEditorTarget : TargetRules { public NeonStreetUEEditorTarget(TargetInfo T) : base(T) { Type = TargetType.Editor; DefaultBuildSettings = BuildSettingsVersion.V6; IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_7; ExtraModuleNames.Add("NeonStreetUE"); } }
