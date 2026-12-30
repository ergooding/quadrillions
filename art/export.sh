#!/bin/bash
# Makes the models again: bash art/export.sh [script ...]. Without names, all of them.
cd "$(dirname "$0")"
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
for name in ${@:-abominations city defenses elevator finds grafted halls industry juggernaut kingdom landscape placeholder town_hall worker works}; do
	"$BLENDER" --background --factory-startup --python-exit-code 1 --python-expr "import sys; sys.path.insert(0, '.'); sys.dont_write_bytecode = True; exec(compile(open('$name.py').read(), '$name.py', 'exec'))" 2>&1 | grep -E "^MADE|Error|error|File \"|^  " &
done
wait
python made_of.py || python3 made_of.py
