# Lets the game skip Windows' joystick search, which can add about 40 seconds to startup.
#
# When Godot 4.3 starts, it asks Windows (DirectInput) to list joysticks. Windows then asks
# every USB input device for its name. A device that doesn't answer, such as some
# Corsair keyboards, costs 5 seconds per request, and Godot has no setting to turn this off.
#
# This writes a tiny dinput8.dll next to Godot. Windows loads it for that copy of Godot
# only, and it answers "not available", so Godot moves on. Xbox-style controllers use a
# different system (XInput) and are not affected. Other joysticks won't be seen by the
# game, which doesn't use any. Nothing in Windows itself is changed.
#
# To undo it, delete dinput8.dll from the Godot folder and remove the call in play.ps1.

param([Parameter(Mandatory)][string]$GodotFolder)

$ErrorActionPreference = 'Stop'
$target = Join-Path $GodotFolder 'dinput8.dll'
if (Test-Path $target) { return }

$image = New-Object byte[] 0x400
function Set-Bytes([int]$at, [byte[]]$bytes) { [Array]::Copy($bytes, 0, $image, $at, $bytes.Length) }
function Set-U16([int]$at, [int]$value) { Set-Bytes $at ([BitConverter]::GetBytes([uint16]$value)) }
function Set-U32([int]$at, [long]$value) { Set-Bytes $at ([BitConverter]::GetBytes([uint32]$value)) }
function Set-U64([int]$at, [long]$value) { Set-Bytes $at ([BitConverter]::GetBytes([uint64]$value)) }
function Set-Text([int]$at, [string]$text) { Set-Bytes $at ([Text.Encoding]::ASCII.GetBytes($text)) }

# DOS and PE headers for a 64-bit DLL with a single section.
Set-Text 0x00 'MZ'
Set-U32 0x3C 0x80              # where the PE header starts
Set-Text 0x80 'PE'
Set-U16 0x84 0x8664            # x64
Set-U16 0x86 1                 # one section
Set-U16 0x94 0xF0              # optional header size
Set-U16 0x96 0x2022            # executable, large addresses, DLL
Set-U16 0x98 0x20B             # PE32+
Set-U32 0x9C 0x200             # code size
Set-U32 0xA8 0x1000            # entry point
Set-U32 0xAC 0x1000            # code start
Set-U64 0xB0 0x180000000       # preferred address
Set-U32 0xB8 0x1000            # section alignment
Set-U32 0xBC 0x200             # file alignment
Set-U16 0xC0 6                 # OS version
Set-U16 0xC8 6                 # subsystem version
Set-U32 0xD0 0x2000            # image size
Set-U32 0xD4 0x200             # header size
Set-U16 0xDC 2                 # Windows GUI
Set-U16 0xDE 0x160             # ASLR and DEP
Set-U64 0xE0 0x100000          # stack reserve
Set-U64 0xE8 0x1000            # stack commit
Set-U64 0xF0 0x100000          # heap reserve
Set-U64 0xF8 0x1000            # heap commit
Set-U32 0x104 16               # data directory count
Set-U32 0x108 0x1040           # export table address
Set-U32 0x10C 0x80             # export table size
Set-Text 0x188 '.text'
Set-U32 0x190 0x200            # section size
Set-U32 0x194 0x1000           # section address
Set-U32 0x198 0x200            # size in file
Set-U32 0x19C 0x200            # position in file
Set-U32 0x1AC 0x60000020       # code, read, execute

# DllMain: return 1
Set-Bytes 0x200 (0xB8,1,0,0,0, 0xC3)
# DirectInput8Create: if (out) *out = null; return E_NOTIMPL
Set-Bytes 0x210 (0x4D,0x85,0xC9, 0x74,0x07, 0x49,0xC7,0x01,0,0,0,0, 0xB8,0x01,0x40,0x00,0x80, 0xC3)

# Export table with the one function Godot uses.
Set-U32 0x24C 0x1080           # DLL name
Set-U32 0x250 1                # first ordinal
Set-U32 0x254 1                # function count
Set-U32 0x258 1                # name count
Set-U32 0x25C 0x1070           # function list
Set-U32 0x260 0x1074           # name list
Set-U32 0x264 0x1078           # ordinal list
Set-U32 0x270 0x1010           # DirectInput8Create's code
Set-U32 0x274 0x1090           # DirectInput8Create's name
Set-Text 0x280 'dinput8.dll'
Set-Text 0x290 'DirectInput8Create'

[IO.File]::WriteAllBytes($target, $image)
