## FlowBody — something that is carried along by a FlowField. Its numbers are in SwarmBody, so that
## C++ can move thousands of them at once without copying anything:
##
## position  where it is (XZ movement; Y stays 0, see Terrain)
## velocity  what it is moving at now, in units/second. It takes time to turn, which makes bodies
##           swing wide around corners
## lane      which part of the stream it keeps to, from 0 to 1. Bodies in different lanes swing from
##           side to side at different times, which spreads them out
## spill     how willing it is to go around a crowd, from 0 to 1. The lowest ones go first; see
##           FlowField.detour_share
## steady    seconds for which it goes straight on because it ran into something
## run       how far it has gone straight on, and heading which way that is. See ChargeAbility
## speed     how fast it moves on plain ground, in units/second
class_name FlowBody
extends SwarmBody
