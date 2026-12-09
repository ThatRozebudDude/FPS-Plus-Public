package extensions.flixel.addons.effects;

import flixel.FlxCamera;
import flixel.addons.effects.FlxSkewedSprite;

class FlxSkewedSpriteExt extends FlxSkewedSprite
{

	override public function isOnScreen(?camera:FlxCamera):Bool{
		return true;
	}

}