#!/usr/bin/env bash
# once after a fresh clone: Epic's stand-in people from the engine's own templates, the pictures, the materials, the code
cd "$(dirname "$0")" && mkdir -p Content/Characters && cp -r "/c/Program Files/Epic Games/UE_5.7/Templates/TemplateResources/High/Characters/Content/Mannequins" Content/Characters/
bash ue.sh build && bash ue.sh py step1_import.py && bash ue.sh py step2_materials.py
