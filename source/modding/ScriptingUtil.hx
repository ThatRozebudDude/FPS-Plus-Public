package modding;

import Binds.KeybindMap;
import Highscore.Rank;
import config.CacheConfig;
import config.Config;
import flixel.FlxBasic;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;
import flixel.util.FlxColor;
import openfl.display.BlendMode as BaseBlendMode;

using StringTools;

class ScriptingUtil
{
	#if BACKWARD_COMPATIBILITY
	//These are deprecated, they are only being kept for backwards compatibility. It is recommended that you use FlxAxes.{axis} instead.
	public static var axisNone(get, never):Int;
	public static inline function get_axisNone()	{ return 0x00; }
	public static var axisX(get, never):Int;
	public static inline function get_axisX()		{ return 0x01; }
	public static var axisY(get, never):Int;
	public static inline function get_axisY()		{ return 0x11; }
	public static var axisXY(get, never):Int;
	public static inline function get_axisXY()		{ return 0x10; }

	//These are deprecated, they are only being kept for backwards compatibility. It is recommended that you use Rank.{rank} instead.
	public static var rankNone(get, never):Rank;
	public static inline function get_rankNone()		{ return Highscore.Rank.none; }
	public static var rankLoss(get, never):Rank;
	public static inline function get_rankLoss()		{ return Highscore.Rank.loss; }
	public static var rankGood(get, never):Rank;
	public static inline function get_rankGood()		{ return Highscore.Rank.good; }
	public static var rankGreat(get, never):Rank;
	public static inline function get_rankGreat()		{ return Highscore.Rank.great; }
	public static var rankExcellent(get, never):Rank;
	public static inline function get_rankExcellent()	{ return Highscore.Rank.excellent; }
	public static var rankPerfect(get, never):Rank;
	public static inline function get_rankPerfect()		{ return Highscore.Rank.perfect; }
	public static var rankGold(get, never):Rank;
	public static inline function get_rankGold()		{ return Highscore.Rank.gold; }
	#end

	public static inline function makeFlxGroup():FlxTypedGroup<FlxBasic>				{ return new FlxTypedGroup<FlxBasic>(); }
	public static inline function makeFlxSpriteGroup():FlxTypedSpriteGroup<FlxSprite>	{ return new FlxTypedSpriteGroup<FlxSprite>(); }

	public static inline function keyFromString(key:String):FlxKey						{ return FlxKey.fromString(key); }

	//Things that should work but don't... kinda...
	public static inline function contains(a:String, b:String):Bool						{ return a.contains(b); }
	public static inline function startsWith(a:String, b:String):Bool					{ return a.startsWith(b); }
	public static inline function endsWith(a:String, b:String):Bool						{ return a.endsWith(b); }
	public static inline function colorFromString(c:String):FlxColor					{ return FlxColor.fromString(c); }

	public static inline function screenCenter(obj:FlxObject, ?x:Bool = true, ?y:Bool = true):Void{ 
		if (x){ obj.x = (FlxG.width - obj.width)	/ 2; }
		if (y){ obj.y = (FlxG.height - obj.height)  / 2; }	
	}

	//Stuff for getting input without using Binds. Useful for adding debug keys and stuff.
	public static inline function anyPressed(keys:Array<String>):Bool{
		var checkKeys:Array<FlxKey> = [];
		for(key in keys){ checkKeys.push(FlxKey.fromString(key)); }
		return FlxG.keys.anyPressed(checkKeys);
	}
	public static inline function anyJustPressed(keys:Array<String>):Bool{
		var checkKeys:Array<FlxKey> = [];
		for(key in keys){ checkKeys.push(FlxKey.fromString(key)); }
		return FlxG.keys.anyJustPressed(checkKeys);
	}
	public static inline function anyJustReleased(keys:Array<String>):Bool{
		var checkKeys:Array<FlxKey> = [];
		for(key in keys){ checkKeys.push(FlxKey.fromString(key)); }
		return FlxG.keys.anyJustReleased(checkKeys);
	}
	
	public static inline function anyPressedController(keys:Array<String>):Bool{
		var r:Bool = false;
		for(key in keys){
			r = FlxG.gamepads.anyPressed(FlxGamepadInputID.fromString(key));
			if(r){ break; }
		}
		return r;
	}
	public static inline function anyJustPressedController(keys:Array<String>):Bool{
		var r:Bool = false;
		for(key in keys){
			r = FlxG.gamepads.anyJustPressed(FlxGamepadInputID.fromString(key));
			if(r){ break; }
		}
		return r;
	}
	public static inline function anyJustReleasedController(keys:Array<String>):Bool{
		var r:Bool = false;
		for(key in keys){
			r = FlxG.gamepads.anyJustReleased(FlxGamepadInputID.fromString(key));
			if(r){ break; }
		}
		return r;
	}
}

class BlendMode
{
	public static var ADD = BaseBlendMode.ADD;
	public static var ALPHA = BaseBlendMode.ALPHA;
	public static var DARKEN = BaseBlendMode.DARKEN;
	public static var DIFFERENCE = BaseBlendMode.DIFFERENCE;
	public static var ERASE = BaseBlendMode.ERASE;
	public static var HARDLIGHT = BaseBlendMode.HARDLIGHT;
	public static var INVERT = BaseBlendMode.INVERT;
	public static var LAYER = BaseBlendMode.LAYER;
	public static var LIGHTEN = BaseBlendMode.LIGHTEN;
	public static var MULTIPLY = BaseBlendMode.MULTIPLY;
	public static var NORMAL = BaseBlendMode.NORMAL;
	public static var OVERLAY = BaseBlendMode.OVERLAY;
	public static var SCREEN = BaseBlendMode.SCREEN;
	public static var SHADER = BaseBlendMode.SHADER;
	public static var SUBTRACT = BaseBlendMode.SUBTRACT;
	public static var COLORDODGE = BaseBlendMode.COLORDODGE;
	public static var COLORBURN = BaseBlendMode.COLORBURN;
	public static var SOFTLIGHT = BaseBlendMode.SOFTLIGHT;
	public static var EXCLUSION = BaseBlendMode.EXCLUSION;
	public static var HUE = BaseBlendMode.HUE;
	public static var SATURATION = BaseBlendMode.SATURATION;
	public static var COLOR = BaseBlendMode.COLOR;
	public static var LUMINOSITY = BaseBlendMode.LUMINOSITY;

	public static function fromString(value:String):BaseBlendMode{
		return switch (value){
			case "add": BaseBlendMode.ADD;
			case "alpha": BaseBlendMode.ALPHA;
			case "darken": BaseBlendMode.DARKEN;
			case "difference": BaseBlendMode.DIFFERENCE;
			case "erase": BaseBlendMode.ERASE;
			case "hardlight": BaseBlendMode.HARDLIGHT;
			case "invert": BaseBlendMode.INVERT;
			case "layer": BaseBlendMode.LAYER;
			case "lighten": BaseBlendMode.LIGHTEN;
			case "multiply": BaseBlendMode.MULTIPLY;
			case "normal": BaseBlendMode.NORMAL;
			case "overlay": BaseBlendMode.OVERLAY;
			case "screen": BaseBlendMode.SCREEN;
			case "shader": BaseBlendMode.SHADER;
			case "subtract": BaseBlendMode.SUBTRACT;
			case "colordodge": BaseBlendMode.COLORDODGE;
			case "colorburn": BaseBlendMode.COLORBURN;
			case "softlight": BaseBlendMode.SOFTLIGHT;
			case "exclusion": BaseBlendMode.EXCLUSION;
			case "hue": BaseBlendMode.HUE;
			case "saturation": BaseBlendMode.SATURATION;
			case "color": BaseBlendMode.COLOR;
			case "luminosity": BaseBlendMode.LUMINOSITY;
			default: null;
		}
	}
}

class FlxTweenType
{
	public static var PERSIST = flixel.tweens.FlxTween.FlxTweenType.PERSIST;
	public static var LOOPING = flixel.tweens.FlxTween.FlxTweenType.LOOPING;
	public static var PINGPONG = flixel.tweens.FlxTween.FlxTweenType.PINGPONG;
	public static var ONESHOT = flixel.tweens.FlxTween.FlxTweenType.ONESHOT;
	public static var BACKWARD = flixel.tweens.FlxTween.FlxTweenType.BACKWARD;
}

class FlxTextBorderStyle
{
	public static var NONE = flixel.text.FlxText.FlxTextBorderStyle.NONE;
	public static var SHADOW = flixel.text.FlxText.FlxTextBorderStyle.SHADOW;
	public static var OUTLINE = flixel.text.FlxText.FlxTextBorderStyle.OUTLINE;
	public static var OUTLINE_FAST = flixel.text.FlxText.FlxTextBorderStyle.OUTLINE_FAST;
}

class FlxAxes
{
	public static var NONE:flixel.util.FlxAxes = flixel.util.FlxAxes.NONE;
	public static var X:flixel.util.FlxAxes = flixel.util.FlxAxes.X;
	public static var XY:flixel.util.FlxAxes = flixel.util.FlxAxes.XY;
	public static var Y:flixel.util.FlxAxes = flixel.util.FlxAxes.Y;

	public static function fromBools(x:Bool, y:Bool):flixel.util.FlxAxes { return flixel.util.FlxAxes.fromBools(x, y); }
	public static function fromString(axes:String):flixel.util.FlxAxes { return flixel.util.FlxAxes.fromString(axes); }
}

class ScriptRank
{
	public static var none:Rank = 		Highscore.Rank.none;
	public static var loss:Rank = 		Highscore.Rank.loss;
	public static var good:Rank = 		Highscore.Rank.good;
	public static var great:Rank = 		Highscore.Rank.great;
	public static var excellent:Rank = 	Highscore.Rank.excellent;
	public static var perfect:Rank = 	Highscore.Rank.perfect;
	public static var gold:Rank = 		Highscore.Rank.gold;
}

class NativeJson
{
	public static inline function parse(text:String):Dynamic{
		return haxe.Json.parse(text);
	}

	public static inline function stringify(value:Dynamic, ?replacer:(key:Dynamic, value:Dynamic) -> Dynamic, ?space:String):String{
		return haxe.Json.stringify(value, replacer, space);
	}
}

//I should really look into a way to do this with a macro.
class ScriptConfig
{
	public static var offset(get, never):Float;
	public static var healthMultiplier(get, never):Float;
	public static var healthDrainMultiplier(get, never):Float;
	public static var comboType(get, never):Int;
	public static var downscroll(get, never):Bool;
	public static var noteGlow(get, never):Bool;
	public static var ghostTapType(get, never):Int;
	public static var framerate(get, never):Int;
	public static var bgDim(get, never):Int;
	public static var noteSplashType(get, never):Int;
	public static var centeredNotes(get, never):Bool;
	public static var scrollSpeedOverride(get, never):Float;
	public static var showComboBreaks(get, never):Bool;
	public static var showFPS(get, never):Bool;
	public static var useGPU(get, never):Bool;
	public static var extraCamMovement(get, never):Bool;
	public static var camBopAmount(get, never):Int;
	public static var showCaptions(get, never):Bool;
	public static var showAccuracy(get, never):Bool;
	public static var showMisses(get, never):Int;
	public static var autoPause(get, never):Bool;
	public static var flashingLights(get, never):Bool;
	public static var fullscreen(get, never):Bool;
	public static var tabOutPause(get, never):Bool;
	public static var volume(get, never):Float;
	public static var muted(get, never):Bool;
	#if UPDATE_CHECKING public static var checkForUpdates(get, never):Bool; #end
	
	public static function get_offset():Float { return Config.offset; }
	public static function get_healthMultiplier():Float { return Config.healthMultiplier; }
	public static function get_healthDrainMultiplier():Float { return Config.healthDrainMultiplier; }
	public static function get_comboType():Int { return Config.comboType; }
	public static function get_downscroll():Bool { return Config.downscroll; }
	public static function get_noteGlow():Bool { return Config.noteGlow; }
	public static function get_ghostTapType():Int { return Config.ghostTapType; }
	public static function get_framerate():Int { return Config.framerate; }
	public static function get_bgDim():Int { return Config.bgDim; }
	public static function get_noteSplashType():Int { return Config.noteSplashType; }
	public static function get_centeredNotes():Bool { return Config.centeredNotes; }
	public static function get_scrollSpeedOverride():Float { return Config.scrollSpeedOverride; }
	public static function get_showComboBreaks():Bool { return Config.showComboBreaks; }
	public static function get_showFPS():Bool { return Config.showFPS; }
	public static function get_useGPU():Bool { return Config.useGPU; }
	public static function get_extraCamMovement():Bool { return Config.extraCamMovement; }
	public static function get_camBopAmount():Int { return Config.camBopAmount; }
	public static function get_showCaptions():Bool { return Config.showCaptions; }
	public static function get_showAccuracy():Bool { return Config.showAccuracy; }
	public static function get_showMisses():Int { return Config.showMisses; }
	public static function get_autoPause():Bool { return Config.autoPause; }
	public static function get_flashingLights():Bool { return Config.flashingLights; }
	public static function get_fullscreen():Bool { return Config.fullscreen; }
	public static function get_tabOutPause():Bool { return Config.tabOutPause; }
	public static function get_volume():Float { return Config.volume; }
	public static function get_muted():Bool { return Config.muted; }
	#if UPDATE_CHECKING public static function get_checkForUpdates():Bool { return Config.checkForUpdates; } #end

	public static function setFramerate(cap:Int, ?useValueInsteadOfSave:Int = -1):Void { Config.setFramerate(cap, useValueInsteadOfSave); }

	public static function load():Void					{ trace("Config.load() is not available in scripts."); }
	public static function write():Void					{ trace("Config.write() is not available in scripts."); }
}

class ScriptModConfig
{
	public static function get(uid:String, name:String):Dynamic{
		return ModConfig.get(uid, name);
	}

	public static function load():Void	{ trace("ModConfig.load() is not available in scripts."); }
	public static function save():Void	{ trace("ModConfig.save() is not available in scripts."); }
}

class ScriptBinds
{
	public static function pressed(input:String):Bool { return Binds.pressed(input); }
	public static function justPressed(input:String):Bool { return Binds.justPressed(input); }
	public static function justReleased(input:String):Bool { return Binds.justReleased(input); }
	public static function pressedKeyboardOnly(input:String):Bool { return Binds.pressedKeyboardOnly(input); }
	public static function justPressedKeyboardOnly(input:String):Bool { return Binds.justPressedKeyboardOnly(input); }
	public static function justReleasedKeyboardOnly(input:String):Bool { return Binds.justReleasedKeyboardOnly(input); }
	public static function pressedControllerOnly(input:String):Bool { return Binds.pressedControllerOnly(input); }
	public static function justPressedControllerOnly(input:String):Bool { return Binds.justPressedControllerOnly(input); }
	public static function justReleasedControllerOnly(input:String):Bool { return Binds.justReleasedControllerOnly(input); }

	public static function init():Void							{ trace("Binds.init() is not available in scripts."); }
	public static function generateDefaultControls():KeybindMap	{ trace("Binds.generateDefaultControls() is not available in scripts. Returning null."); return null; }
	public static function setControls():Void					{ trace("Binds.setControls() is not available in scripts."); }
	public static function saveControls():Void					{ trace("Binds.saveControls() is not available in scripts."); }
	public static function checkForRepair():Bool				{ trace("Binds.checkForRepair() is not available in scripts. Returning false."); return false; }
	public static function repairControls():KeybindMap			{ trace("Binds.repairControls() is not available in scripts. Returning null."); return null; }
	public static function resetToDefaultControls():Void		{ trace("Binds.resetToDefaultControls() is not available in scripts."); }
}

class ScriptCacheConfig
{
	public static var characters(get, never):Null<Bool>;
	public static var graphics(get, never):Null<Bool>;
	
	public static inline function get_characters() { return CacheConfig.characters; }
	public static inline function get_graphics() { return CacheConfig.graphics; }
	
	#if BACKWARD_COMPATIBILITY
	public static var music(get, never):Null<Bool>;
	public static inline function get_music() {
		trace("Music caching is no longer supported. This function will always return false for backwards compatibility and should be removed from scripts if possible.");
		return false;
	}
	#end

	public static function check():Void	{ trace("CacheConfig.check() is not available in scripts."); }
}