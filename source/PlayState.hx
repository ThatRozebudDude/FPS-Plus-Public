package;

import utils.Constants;
import flixel.graphics.frames.FlxBitmapFont;
import extensions.flixel.text.FlxBitmapTextExt;
import Chart.NoteDefinition;
import flixel.util.typeLimit.OneOfTwo;
import Chart.ChartFormat;
import Chart.EventDefinition;
import Chart.EventFormat;
import caching.*;
import config.*;
import cutscenes.*;
import data.OrderedMap;
import editors.*;
import editors.chart.ChartingState;
import events.*;
import extensions.flixel.FlxCameraExt;
import extensions.flixel.FlxTextExt;
import flixel.FlxBasic;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxSort;
import flixel.util.FlxTimer;
import haxe.Json;
import menus.config.*;
import menus.freeplay.FreeplayState;
import menus.mainMenu.MainMenuState;
import menus.results.ResultsState;
import menus.story.StoryMenuState;
import modding.PolymodHandler;
import note.*;
import note.NoteType.NoteTypeDefinition;
import objects.*;
import openfl.filters.ShaderFilter;
import openfl.system.System;
import openfl.utils.Assets;
import scripts.Script;
import scripts.ScriptableScript;
import shaders.*;
import stages.*;
import transition.data.*;
import ui.*;

using StringTools;

class PlayState extends MusicBeatState
{

	public static var instance:PlayState = null;

	#if BACKWARD_COMPATIBILITY
	public static var SONG(get, never):Dynamic;
	static function get_SONG():Dynamic{
		return {
			song: chart.meta.song,
			notes: [],
			bpm: chart.meta.bpm[0].bpm,
			speed: chart.meta.scroll,
			player1: chart.meta.player,
			player2: chart.meta.opponent,
			stage: chart.meta.stage,
			gf: chart.meta.speaker
		}
	}

	public static var EVENTS(get, never):Dynamic;
	static function get_EVENTS():Dynamic{
		return { events: [] }
	}
	#end

	public static var curStage:String = "";
	public static var chart:ChartFormat;
	public static var events:EventFormat;
	public static var isStoryMode:Bool = false;
	public static var storyWeek:Int = 0;
	public static var storyPlaylist:Array<String> = [];
	public static var storyDifficulty:Int = 1;
	public static var fromChartEditor:Bool = false;
	public var keepFromChartEditor:Bool = false;
	public static var overrideInsturmental:String = "";
	
	public static var returnLocation:String = "main";

	public var uiSkin:String = null;

	public static var uiSkinNames = {
		comboPopup: "Default",
		countdown: "Default",
		note: "Default",
		playerNotes: "Default",
		opponentNotes: "Default"
	};

	var previousReportedSongTime:Float = -1;
	
	private var canHit:Bool = false;
	private var missTime:Float = 0;

	private var invuln:Bool = false;
	private var invulnTime:Float = 0;

	public var forceMissNextNote:Bool = false;

	public var camFocus:String = "";
	private var camTween:FlxTween;
	private var camZoomTween:FlxTween;
	private var camZoomAdjustTween:FlxTween;
	private var uiZoomTween:FlxTween;
	public var defaultCameraTime:Float = 1.9;
	public var defaultCameraEase:flixel.tweens.EaseFunction = FlxEase.expoOut;

	public var camFollow:FlxPoint;
	public var camFollowFinal:FlxObject;

	public var camFollowOffset:FlxPoint;
	private var offsetTween:FlxTween;
	private var returnedToCenter:Bool = true;
	public var defaultCameraOffsetTime:Float = 1.4;
	public var defaultCameraOffsetEase:flixel.tweens.EaseFunction = FlxEase.expoOut;

	public var camFollowShake:FlxPoint;
	private var shakeTween:FlxTween;
	private var shakeReturnTween:FlxTween;
	
	public var camOffsetAmount:Float = 10;

	#if BACKWARD_COMPATIBILITY public var autoCam:Bool = true; #end
	public var autoZoom:Bool = true;
	public var autoUi:Bool = true;
	public var autoCamBop:Bool = true;

	public var iconBopFrequency:Int = 1;
	public var iconBopOffset:Int = 0;
	public var camBopFrequency:Int = 4;
	public var camBopOffset:Int = 0;
	public var camBopIntensity:Float = 1;

	public var tweenManager:FlxTweenManager = new FlxTweenManager();
	public var timerManager:FlxTimerManager = new FlxTimerManager();

	public var instSong:String = null;
	public var vocals:FlxSound;
	public var vocalsOther:FlxSound;
	public var vocalType:VocalType = combinedVocalTrack;
	public var canChangeVocalVolume:Bool = true;
	public var songPlaybackSpeed:Float = 1;

	public var scrollSpeedMultiplierOpponent(default, set):Float = 1;
	public var scrollSpeedMultiplierPlayer(default, set):Float = 1;
	public var scrollSpeedMultiplierOpponentTween:FlxTween;
	public var scrollSpeedMultiplierPlayerTween:FlxTween;

	public var dad:Character;
	public var gf:Character;
	public var boyfriend:Character;

	public var backgroundLayer:FlxGroup = new FlxGroup();
	public var gfLayer:FlxGroup = new FlxGroup();
	public var middleLayer:FlxGroup = new FlxGroup();
	public var characterLayer:FlxGroup = new FlxGroup();
	public var foregroundLayer:FlxGroup = new FlxGroup();
	public var hudLayer:FlxGroup = new FlxGroup();
	public var overlayLayer:FlxGroup = new FlxGroup();

	//Wacky input stuff=========================

	public var allowPlayerInput:Bool = true;

	private var upTime:Int = 0;
	private var downTime:Int = 0;
	private var leftTime:Int = 0;
	private var rightTime:Int = 0;

	private var upPress:Bool = false;
	private var downPress:Bool = false;
	private var leftPress:Bool = false;
	private var rightPress:Bool = false;
	
	private var upRelease:Bool = false;
	private var downRelease:Bool = false;
	private var leftRelease:Bool = false;
	private var rightRelease:Bool = false;

	private var upHold:Bool = false;
	private var downHold:Bool = false;
	private var leftHold:Bool = false;
	private var rightHold:Bool = false;

	//End of wacky input stuff===================

	private var autoplay:Bool = false;
	public var preventScoreSaving:Bool = false;

	public var notes:FlxTypedGroup<Note>;
	public var noteSustains:FlxTypedGroup<NoteSustain>;

	static final NOTE_SPAWN_AHEAD_TIME:Float = 3000;
	public var unspawnedNoteData:Array<NoteDefinition>;

	public var activeSustains:Array<NoteSustain> = [];

	public var playerNotesInRange:Array<Bool> = [false, false, false, false];
	public var opponentNotesInRange:Array<Bool> = [false, false, false, false];
	
	public var anyPlayerNoteInRange(get, never):Bool;
	public var anyOpponentNoteInRange(get, never):Bool;

	inline function get_anyPlayerNoteInRange():Bool{
		return playerNotesInRange[0] || playerNotesInRange[1] || playerNotesInRange[2] || playerNotesInRange[3];
	}
	inline function get_anyOpponentNoteInRange():Bool{
		return opponentNotesInRange[0] || opponentNotesInRange[1] || opponentNotesInRange[2] || opponentNotesInRange[3];
	}
 
	public var strumLineVerticalPosition:Float = Config.downscroll ? 625 : 95;

	private static var prevCamFollow:FlxObject;

	public var playerStrums:FlxTypedGroup<FlxSprite>;
	public var enemyStrums:FlxTypedGroup<FlxSprite>;

	public var playerCovers:FlxTypedGroup<NoteHoldCover>;
	public var enemyCovers:FlxTypedGroup<NoteHoldCover>;

	public var health:Float = 1;
	public var healthLerp:Float = 1;
	public var canDie:Bool = true;
	#if BACKWARD_COMPATIBILITY public var healthAdjustOverride:Null<Float> = null; #end
	public var deathCharacterOverride:Null<String> = null;

	public var combo:Int = 0;

	public var healthBar:FlxSprite;
	public var healthBarShader:SplitBarShader;

	public var songStarted:Bool = false;
	public var startedCountdown:Bool = false;

	public var iconP1:HealthIcon;
	public var iconP2:HealthIcon;
	public var camHUD:FlxCameraExt;
	public var camGame:FlxCameraExt;
	public var camOverlay:FlxCameraExt;
	private var camGameZoomAdjust:Float = 0;
	public var showingAlternateIcons:Bool = false;

	public var defaultIconBopScale:Float = 1.2;
	public var defaultIconBopTime:Float = 0.33;
	public var defaultIconBopEase:flixel.tweens.EaseFunction = FlxEase.quintOut;

	public var hudShader:AlphaShader = new AlphaShader(1);

	public var eventList:Array<EventDefinition> = [];

	public var comboUI:ComboPopup;
	public var minCombo:Int = 10;
	public var comboUiGroup:FlxTypedGroup<ComboPopup>;

	public var stage:BaseStage;

	public var scoreTxt:FlxBitmapTextExt;

	public var ccText:SongCaptions;

	public var songStats:ScoreStats = {
		score: 0,
		highestCombo: 0,
		accuracy: 0.0,
		sickCount: 0,
		goodCount: 0,
		badCount: 0,
		shitCount: 0,
		susCount: 0,
		missCount: 0,
		comboBreakCount: 0,
	};

	private var previouslyTrackedSongStats:ScoreStats = {
		score: -1,
		highestCombo: 0,
		accuracy: 0.0,
		sickCount: 0,
		goodCount: 0,
		badCount: 0,
		shitCount: 0,
		susCount: 0,
		missCount: 0,
		comboBreakCount: 0,
	};

	public static var weekStats:ScoreStats = {
		score: 0,
		highestCombo: 0,
		accuracy: 0.0,
		sickCount: 0,
		goodCount: 0,
		badCount: 0,
		shitCount: 0,
		susCount: 0,
		missCount: 0,
		comboBreakCount: 0,
	};

	public var defaultCamZoom:Float = 1.05;

	public var inCutscene:Bool = false;
	public var inVideoCutscene:Bool = false;
	public var inEndingCutscene:Bool = false;

	public var songEnded:Bool = false;

	var startCutscene:Dynamic = null;
	var startCutsceneStoryOnly:Bool = false;
	var startCutscenePlayOnce:Bool = false;
	var endCutscene:Dynamic = null;
	var endCutsceneStoryOnly:Bool = false;
	var endCutscenePlayOnce:Bool = false;

	public var managedSounds:Array<FlxSound> = [];
	var missNoteSound:FlxSound;

	public var scripts:OrderedMap<String, Script> = new OrderedMap<String, Script>();

	public static var replayStartCutscene:Bool = true;
	public static var replayEndCutscene:Bool = true;

	public var bfBopEvery:Int = 2;
	public var bfBopOffset:Int = 1;
	public var dadBopEvery:Int = 2;
	public var dadBopOffset:Int = 0;
	public var gfBopEvery:Int = 1;
	public var gfBopOffset:Int = 0;

	public static var sectionStart:Bool =  false;
	public static var sectionStartTime:Float =  0;

	var endingSong:Bool = false;

	public var forceCenteredNotes:Bool = false;

	public var meta:SongMetaTags;

	public var metadata:Dynamic = null;

	private var paused(default, set):Bool = false;
	private var canPause:Bool = false;

	public var arbitraryData:Map<String, Dynamic> = new Map<String, Dynamic>();
	
	override public function create(){

		instance = this;
		FlxG.mouse.visible = false;
		add(tweenManager);
		add(timerManager);

		FlxG.signals.preStateSwitch.addOnce(preStateChange);

		customTransIn = new ScreenWipeIn(1.2);
		customTransOut = new ScreenWipeOut(0.6);

		Conductor.countBeats = false;

		if(FlxG.sound.music != null && FlxG.sound.music.playing){
			FlxG.sound.music.stop();
		}

		if(overrideInsturmental != ""){
			instSong = overrideInsturmental;
			overrideInsturmental = "";
		}

		metadata = Utils.defaultSongMetadata(chart.meta.song.replace("-", " "));

		if(Utils.exists("assets/data/songs/" + chart.meta.song.toLowerCase() + "/meta.json")){
			var jsonMeta = Json.parse(Utils.getText("assets/data/songs/" + chart.meta.song.toLowerCase() + "/meta.json"));
			if(jsonMeta.name != null)				{ metadata.name = jsonMeta.name; }
			if(jsonMeta.artist != null)				{ metadata.artist = jsonMeta.artist; }
			if(jsonMeta.album != null)				{ metadata.album = jsonMeta.album; }
			if(jsonMeta.difficulties != null)		{ metadata.difficulties = jsonMeta.difficulties; }
			if(jsonMeta.difficultySet != null)		{ metadata.difficultySet = jsonMeta.difficultySet; }
			if(jsonMeta.compatibleInsts != null)	{ metadata.compatibleInsts = jsonMeta.compatibleInsts; }
			if(jsonMeta.mixName != null)			{ metadata.mixName = jsonMeta.mixName; }
			if(jsonMeta.pauseMusic != null)			{ metadata.pauseMusic = jsonMeta.pauseMusic; }
		}

		inCutscene = false;

		songPreload();
		
		Config.setFramerate(Constants.GAME_FRAMERATE);

		//Set up all tweens so they can be cancelled without a null check.
		camTween = tweenManager.tween(this, {}, 0);
		camZoomTween = tweenManager.tween(this, {}, 0);
		uiZoomTween = tweenManager.tween(this, {}, 0);
		offsetTween = tweenManager.tween(this, {}, 0);
		shakeTween = tweenManager.tween(this, {}, 0);
		shakeReturnTween = tweenManager.tween(this, {}, 0);
		camZoomAdjustTween = tweenManager.tween(this, {}, 0);
		scrollSpeedMultiplierOpponentTween = tweenManager.tween(this, {}, 0);
		scrollSpeedMultiplierPlayerTween = tweenManager.tween(this, {}, 0);
		
		canHit = !(Config.ghostTapType > 0);

		camGame = new FlxCameraExt();

		camOverlay = new FlxCameraExt();
		camOverlay.bgColor.alpha = 0;

		camHUD = new FlxCameraExt();
		camHUD.bgColor.alpha = 0;
		camHUD.filters = [new ShaderFilter(hudShader.shader)];

		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camOverlay, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.setDefaultDrawTarget(camGame, true);

		if(chart == null){
			chart = Chart.getEmptyChart();
		}

		Conductor.setBPMChanges(chart.meta.bpm);
		Conductor.offset = -Config.offset;

		gf = new Character(400, 130, chart.meta.speaker, false, true);
		dad = new Character(100, 100, chart.meta.opponent);
		boyfriend = new Character(770, 450, chart.meta.player, true);

		for(missSound in boyfriend.missSounds){
			FlxG.sound.cache(Paths.sound(missSound));
		}

		/*
			Moving the onAdd to PlayState since the old way I did it relied on update being called at least once which meant
			it wasn't really an "on add" it was more of a "first update" and it was causing a few issues (namely the camera
			position at the begining of Tutorial wasn't correct becuase the move happened after the camera position was set)
		*/

		function onCharacterAdded(obj:FlxBasic){
			if(Type.getClass(obj) == Character){
				var char = cast(obj, Character);
				if(!char.debugMode && char.characterInfo.info.functions.add != null){
					char.characterInfo.info.functions.add(char);
				}
			}
		}

		backgroundLayer.memberAdded.add(onCharacterAdded);
		gfLayer.memberAdded.add(onCharacterAdded);
		middleLayer.memberAdded.add(onCharacterAdded);
		characterLayer.memberAdded.add(onCharacterAdded);
		foregroundLayer.memberAdded.add(onCharacterAdded);
		hudLayer.memberAdded.add(onCharacterAdded);
		overlayLayer.memberAdded.add(onCharacterAdded);

		if(ScriptableStage.listScriptClasses().contains("stages." + chart.meta.stage)){
			stage = ScriptableStage.scriptInit("stages." + chart.meta.stage);
		}
		#if BACKWARD_COMPATIBILITY
		else if(ScriptableStage.listScriptClasses().contains(chart.meta.stage)){
			stage = ScriptableStage.scriptInit(chart.meta.stage);
		}
		#end
		else{
			stage = new BaseStage();
		}

		if(stage.extraCameraMovementAmount != null){
			camOffsetAmount = stage.extraCameraMovementAmount;
		}

		curStage = stage.name;

		//Set the start point of the characters.
		if((stage.useStartPoints && !stage.overrideBfStartPoints) || (!stage.useStartPoints && stage.overrideBfStartPoints)){
			boyfriend.setPosition(stage.bfStart.x - ((boyfriend.getFrameWidth() * boyfriend.getScale().x)/2), stage.bfStart.y - (boyfriend.getFrameHeight() * boyfriend.getScale().y));
		}
		if((stage.useStartPoints && !stage.overrideDadStartPoints) || (!stage.useStartPoints && stage.overrideDadStartPoints)){
			dad.setPosition(stage.dadStart.x - ((dad.getFrameWidth() * dad.getScale().x)/2), stage.dadStart.y - (dad.getFrameHeight() * dad.getScale().y));
		}
		if((stage.useStartPoints && !stage.overrideGfStartPoints) || (!stage.useStartPoints && stage.overrideGfStartPoints)){
			gf.setPosition(stage.gfStart.x - ((gf.getFrameWidth() * gf.getScale().x)/2), stage.gfStart.y - (gf.getFrameHeight() * gf.getScale().y));
		}
		
		boyfriend.reposition();
		dad.reposition();
		gf.reposition();

		if(boyfriend.characterInfo.info.bopFrequency != null)	{ bfBopEvery = boyfriend.characterInfo.info.bopFrequency; }
		if(dad.characterInfo.info.bopFrequency != null)			{ dadBopEvery = dad.characterInfo.info.bopFrequency; }
		if(gf.characterInfo.info.bopFrequency != null)			{ gfBopEvery = gf.characterInfo.info.bopFrequency; }

		gfLayer.add(gf);
		characterLayer.add(dad);
		characterLayer.add(boyfriend);

		add(backgroundLayer);
		add(gfLayer);
		add(middleLayer);
		add(characterLayer);
		add(foregroundLayer);

		add(overlayLayer);
		overlayLayer.cameras = [camOverlay];

		var camPos:FlxPoint = new FlxPoint(FlxMath.lerp(getOpponentFocusPosition().x, getBfFocusPosition().x, 0.5), FlxMath.lerp(getOpponentFocusPosition().y, getBfFocusPosition().y, 0.5));

		if(stage.cameraStartPosition != null){
			camPos.set(stage.cameraStartPosition.x, stage.cameraStartPosition.y);
		}

		/*//Start pos debug shit. I'll leave it in for now incase everything breaks.
		var dadPos = new FlxSprite(dad.getGraphicMidpoint().x, dad.y + (dad.getFrameHeight() * dad.scale.y)).makeGraphic(24, 24, 0xFFFF00FF);
		var bfPos = new FlxSprite(boyfriend.getGraphicMidpoint().x, boyfriend.y + (boyfriend.getFrameHeight() * boyfriend.scale.y)).makeGraphic(24, 24, 0xFF00FFFF);
		var gfPos = new FlxSprite(gf.getGraphicMidpoint().x, gf.y + (gf.getFrameHeight() * gf.scale.y)).makeGraphic(24, 24, 0xFFFF0000);

		add(dadPos);
		add(bfPos);
		add(gfPos);

		trace("dad: " + dadPos.x + ", " + dadPos.y);
		trace("bf: " + bfPos.x + ", " + bfPos.y);
		trace("gf: " + gfPos.x + ", " + gfPos.y);*/

		for(type => data in stage.extraData){
			switch(type){
				case "forceCenteredNotes":
					forceCenteredNotes = data;
				default:
					//Do nothing by default.
			}
		}

		comboUiGroup = new FlxTypedGroup<ComboPopup>();
		add(comboUiGroup);

		Conductor.songPosition = -5000;

		playerStrums = new FlxTypedGroup<FlxSprite>();
		enemyStrums = new FlxTypedGroup<FlxSprite>();
		add(playerStrums);
		add(enemyStrums);

		playerCovers = new FlxTypedGroup<NoteHoldCover>();
		enemyCovers = new FlxTypedGroup<NoteHoldCover>();

		noteSustains = new FlxTypedGroup<NoteSustain>();
		add(noteSustains);
		
		notes = new FlxTypedGroup<Note>();
		add(notes);

		add(playerCovers);
		add(enemyCovers);

		camFollow = new FlxPoint();
		camFollowOffset = new FlxPoint();
		camFollowShake = new FlxPoint();
		camFollowFinal = new FlxObject(0, 0, 1, 1);

		camFollow.set(camPos.x, camPos.y);
		camFollowFinal.setPosition(camPos.x, camPos.y);

		add(camFollowFinal);

		camGame.follow(camFollowFinal, LOCKON);

		defaultCamZoom = stage.startingZoom;
		
		camGame.zoom = defaultCamZoom;

		camGame.focusOn(camFollowFinal.getPosition());

		FlxG.worldBounds.set(0, 0, FlxG.width, FlxG.height);

		if(Utils.exists(Paths.json(chart.meta.song.toLowerCase() + "/meta"))){
			meta = new SongMetaTags(0, 144, chart.meta.song.toLowerCase());
			meta.cameras = [camHUD];
			add(meta);
		}

		healthBar = new FlxSprite(0, (Config.downscroll ? FlxG.height * 0.1 : FlxG.height * 0.875)-1).loadGraphic(Paths.image("ui/healthBar"));
		healthBar.scrollFactor.set();
		healthBar.screenCenter(X);
		healthBarShader = new SplitBarShader(boyfriend.characterColor, dad.characterColor, 0.5, 5);
		healthBar.shader = healthBarShader.shader;

		scoreTxt = new FlxBitmapTextExt(0, 687, "", FlxBitmapFont.fromAngelCode(Paths.image("ui/vcrFontOutline"), Paths.file("ui/vcrFontOutline", "images", "fnt")));
		scoreTxt.fieldWidth = 800;
		scoreTxt.screenCenter(X);

		iconP1 = new HealthIcon(boyfriend.iconName, true);
		iconP1.y = healthBar.y - (iconP1.height / 2) + iconP1.yOffset;

		iconP2 = new HealthIcon(dad.iconName, false);
		iconP2.y = healthBar.y - (iconP2.height / 2) + iconP2.yOffset;

		ccText = new SongCaptions(Config.downscroll);
		ccText.scrollFactor.set();
		
		add(healthBar);
		add(iconP2);
		add(iconP1);
		add(scoreTxt);
		if(Config.showCaptions){ add(ccText); } 

		playerStrums.cameras = [camHUD];
		enemyStrums.cameras = [camHUD];
		playerCovers.cameras = [camHUD];
		enemyCovers.cameras = [camHUD];
		healthBar.cameras = [camHUD];
		iconP1.cameras = [camHUD];
		iconP2.cameras = [camHUD];
		scoreTxt.cameras = [camHUD];
		ccText.cameras = [camHUD];

		healthBar.visible = false;
		iconP1.visible = false;
		iconP2.visible = false;
		scoreTxt.visible = false;

		add(hudLayer);
		hudLayer.cameras = [camHUD];

		//Get and run cutscene stuff
		if(Utils.exists("assets/data/songs/" + chart.meta.song.toLowerCase() + "/cutscene.json") && !fromChartEditor){
			trace("song has cutscene info");
			var cutsceneJson = Json.parse(Utils.getText("assets/data/songs/" + chart.meta.song.toLowerCase() + "/cutscene.json"));
			if(Type.typeof(cutsceneJson.startCutscene) == TObject){
				if(cutsceneJson.startCutscene.storyOnly != null) {startCutsceneStoryOnly = cutsceneJson.startCutscene.storyOnly;}
				if((!startCutsceneStoryOnly || (startCutsceneStoryOnly && isStoryMode)) ){
					var startCutsceneArgs = [];
					if(cutsceneJson.startCutscene.args != null) {startCutsceneArgs = cutsceneJson.startCutscene.args;}
					if(cutsceneJson.startCutscene.playOnce != null) {startCutscenePlayOnce = cutsceneJson.startCutscene.playOnce;}
					if((startCutscenePlayOnce ? replayStartCutscene : true)){
						var cutsceneClassName:String = cutsceneJson.startCutscene.name;
						if(ScriptableCutscene.listScriptClasses().contains("cutscenes."+cutsceneClassName)){
							cutsceneClassName = "cutscenes."+cutsceneClassName;
						}
						startCutscene = ScriptableCutscene.scriptInit(cutsceneClassName, startCutsceneArgs);
					}
				}
			}

			if(Type.typeof(cutsceneJson.endCutscene) == TObject){
				if(cutsceneJson.endCutscene.storyOnly != null) {endCutsceneStoryOnly = cutsceneJson.endCutscene.storyOnly;}
				if((!endCutsceneStoryOnly || (endCutsceneStoryOnly && isStoryMode)) ){
					var endCutsceneArgs = [];
					if(cutsceneJson.endCutscene.args != null) {endCutsceneArgs = cutsceneJson.endCutscene.args;}
					if(cutsceneJson.endCutscene.playOnce != null) {endCutscenePlayOnce = cutsceneJson.endCutscene.playOnce;}
					var cutsceneClassName:String = cutsceneJson.endCutscene.name;
					if(ScriptableCutscene.listScriptClasses().contains("cutscenes."+cutsceneClassName)){
						cutsceneClassName = "cutscenes."+cutsceneClassName;
					}
					endCutscene = ScriptableCutscene.scriptInit(cutsceneClassName, endCutsceneArgs);
				}
			}
		}

		var globalScripts:Array<String> = [];
		if(Utils.exists(Paths.text("globalScripts", "data/scripts"))){
			var globalScriptsText:String = Utils.getText(Paths.text("globalScripts", "data/scripts"));
			globalScripts = globalScriptsText.split("\n");
			for(i in 0...globalScripts.length){
				globalScripts[i] = globalScripts[i].trim();
			}
		}

		var scriptList:Array<String> = [];
		if(Utils.exists(Paths.json("scripts", "data/songs/" + chart.meta.song.toLowerCase()))){
			trace("song has scripts");
			var scriptJson = Json.parse(Utils.getText(Paths.json("scripts", "data/songs/" + chart.meta.song.toLowerCase())));
			scriptList = scriptJson.scripts;

			//Remove duplicates from song script list.
			scriptList = Utils.removeDuplicates(scriptList);
		}

		//Remove duplicates from global script list.
		globalScripts = Utils.removeDuplicates(globalScripts, [scriptList]);
		
		//Combine song and global script list.
		scriptList = scriptList.concat(globalScripts);

		while(scriptList.contains("")){
			scriptList.remove("");
		}
		
		scripts.set("___STAGE_SCRIPT___", stage);

		for(script in scriptList){
			if(ScriptableScript.listScriptClasses().contains("scripts."+script)){
				var scriptToAdd:Script = ScriptableScript.scriptInit("scripts."+script);
				scripts.set(script, scriptToAdd);
			}
			#if BACKWARD_COMPATIBILITY
			else if(ScriptableScript.listScriptClasses().contains(script)){
				var scriptToAdd:Script = ScriptableScript.scriptInit(script);
				scripts.set(script, scriptToAdd);
			}
			#end
		}

		var bgDim = new FlxSprite(1280 / -2, 720 / -2).makeGraphic(1, 1, FlxColor.BLACK);
		bgDim.scale.set(1280*2, 720*2);
		bgDim.updateHitbox();
		bgDim.cameras = [camOverlay];
		bgDim.alpha = Config.bgDim/10;
		add(bgDim);

		if(fromChartEditor){
			preventScoreSaving = true;
			if(ChartingState.persistPlaybackRate){
				songPlaybackSpeed = ChartingState.playbackRateValue;
			}
		}

		for(script in scripts){ script.create(); }

		uiSkinNames = {
			comboPopup: "Default",
			countdown: "Default",
			note: "Default",
			playerNotes: "Default",
			opponentNotes: "Default"
		};

		if(uiSkin == null){
			uiSkin = stage.uiSkin;
		}

		if(uiSkin != null && Utils.exists(Paths.json(uiSkin, "data/uiSkins"))){
			var skinJson = Json.parse(Utils.getText(Paths.json(uiSkin, "data/uiSkins")));

			if(skinJson.note != null){
				if(ScriptableNoteSkin.listScriptClasses().contains("noteskins."+skinJson.note)){ uiSkinNames.note = skinJson.note; }
				#if BACKWARD_COMPATIBILITY
				else if(ScriptableNoteSkin.listScriptClasses().contains(skinJson.note)){ uiSkinNames.note = skinJson.note; }
				#end
			}
			if(skinJson.comboPopup != null && Utils.exists(Paths.json(skinJson.comboPopup, "data/uiSkins/comboPopup"))){ uiSkinNames.comboPopup = skinJson.comboPopup; }
			if(skinJson.countdown != null && Utils.exists(Paths.json(skinJson.countdown, "data/uiSkins/countdown"))){ uiSkinNames.countdown = skinJson.countdown; }
			if(skinJson.playerNotes != null && Utils.exists(Paths.json(skinJson.playerNotes, "data/uiSkins/hudNote"))){ uiSkinNames.playerNotes = skinJson.playerNotes; }
			if(skinJson.opponentNotes != null && Utils.exists(Paths.json(skinJson.opponentNotes, "data/uiSkins/hudNote"))){ uiSkinNames.opponentNotes = skinJson.opponentNotes; }
		}

		Note.defaultSkin = uiSkinNames.note;

		generateStaticArrows(0);
		generateStaticArrows(1);

		generateComboPopup();
		generateSong();

		notes.cameras = [camHUD];
		noteSustains.cameras = [camHUD];

		eventList = events.events.copy();
		eventList.sort(sortByEvents);
		for(event in eventList){
			preprocessEvent(event.tag);
		}
		
		cutsceneCheck();

		super.create();

		for(script in scripts){ script.postCreate(); }

		if(boyfriend.characterInfo.info.functions.postScript != null){
			boyfriend.characterInfo.info.functions.postScript(boyfriend);
		}
		if(dad.characterInfo.info.functions.postScript != null){
			dad.characterInfo.info.functions.postScript(dad);
		}
		if(gf.characterInfo.info.functions.postScript != null){
			gf.characterInfo.info.functions.postScript(gf);
		}
	}

	function cutsceneCheck():Void{
		if(startCutscene != null && (startCutscenePlayOnce ? replayStartCutscene : true)){
			if(!stage.instantStart){ countdownPreload(); }
			add(startCutscene);
			inCutscene = true;
			startCutscene.start();
		}
		else{
			if(!stage.instantStart){
				countdownPreload();
				startCountdown();
			}
			else{
				instantStart();
			}
		}
		replayStartCutscene = true;
	}

	function updateAccuracy(){
		songStats.accuracy = Scoring.calculateAccuracy(songStats.sickCount, songStats.goodCount, songStats.badCount, songStats.shitCount, songStats.missCount);
	}

	//Preload countdown audio and graphics for the countdown because sometimes it lags the game when starting countdown from a cutscene I guess.
	public function countdownPreload():Void{
		var countdownSkinName:String = uiSkinNames.countdown;
		var countdownSkin:CountdownSkinBase = new CountdownSkinBase(countdownSkinName);

		//Audio Cache
		if(countdownSkin.info.first.audioPath != null){
			FlxG.sound.cache(Paths.sound(countdownSkin.info.first.audioPath));
		}
		if(countdownSkin.info.second.audioPath != null){
			FlxG.sound.cache(Paths.sound(countdownSkin.info.second.audioPath));
		}
		if(countdownSkin.info.third.audioPath != null){
			FlxG.sound.cache(Paths.sound(countdownSkin.info.third.audioPath));
		}
		if(countdownSkin.info.fourth.audioPath != null){
			FlxG.sound.cache(Paths.sound(countdownSkin.info.fourth.audioPath));
		}

		//Preload graphics in local cache.
		//Fun side effect of how Paths.image is done is that just calling it on it's own will load a graphic into the cache even if it doesn't get used.
		if(countdownSkin.info.first.graphicPath != null){
			Paths.image(countdownSkin.info.first.graphicPath);
		}
		if(countdownSkin.info.second.graphicPath != null){
			Paths.image(countdownSkin.info.second.graphicPath);
		}
		if(countdownSkin.info.third.graphicPath != null){
			Paths.image(countdownSkin.info.third.graphicPath);
		}
		if(countdownSkin.info.fourth.graphicPath != null){
			Paths.image(countdownSkin.info.fourth.graphicPath);
		}
	}

	var startTimer:FlxTimer;

	public function startCountdown():Void{
		if(songStarted){ return; }

		inCutscene = false;
		startedCountdown = true;
		canPause = true;

		healthBar.visible = true;
		iconP1.visible = true;
		iconP2.visible = true;
		scoreTxt.visible = true;

		playStaticArrowEntrance();

		Conductor.songPosition = (sectionStart ? sectionStartTime : 0) - (Conductor.getCrotchetMs() * 5);

		var swagCounter:Int = 0;

		var countdownSkinName:String = uiSkinNames.countdown;
		var countdownSkin:CountdownSkinBase = new CountdownSkinBase(countdownSkinName);

		executeEventsAtStart();

		for(script in scripts){ script.countdownBeat(-1); }

		if(boyfriend.characterInfo.info.functions.countdownBeat != null){
			boyfriend.characterInfo.info.functions.countdownBeat(boyfriend, -1);
		}
		if(dad.characterInfo.info.functions.countdownBeat != null){
			dad.characterInfo.info.functions.countdownBeat(dad, -1);
		}
		if(gf.characterInfo.info.functions.countdownBeat != null){
			gf.characterInfo.info.functions.countdownBeat(gf, -1);
		}

		startTimer = new FlxTimer().start(Conductor.getCrotchet(), function(tmr:FlxTimer){
			if(gfBopEvery > 0 && (swagCounter - gfBopOffset) % gfBopEvery == 0 && swagCounter != 4){
				gf.dance();
			}

			if(dadBopEvery > 0 && (swagCounter - dadBopOffset) % dadBopEvery == 0 && swagCounter != 4){
				dad.dance();
			}

			if(bfBopEvery > 0 && (swagCounter - bfBopOffset) % bfBopEvery == 0 && swagCounter != 4){
				boyfriend.dance();
			}
			
			switch(swagCounter){
				case 0:
					if(countdownSkin.info.first.audioPath != null){
						playSound(Paths.sound(countdownSkin.info.first.audioPath), 0.6);
					}
					if(countdownSkin.info.first.graphicPath != null){
						var countdownSprite:FlxSprite = new FlxSprite().loadGraphic(Paths.image(countdownSkin.info.first.graphicPath));
						countdownSprite.scrollFactor.set();
						countdownSprite.antialiasing = countdownSkin.info.first.antialiasing;
			
						countdownSprite.setGraphicSize(countdownSprite.width * countdownSkin.info.first.scale);
						countdownSprite.updateHitbox();
			
						countdownSprite.screenCenter();
						countdownSprite.x += countdownSkin.info.first.offset.x;
						countdownSprite.y += countdownSkin.info.first.offset.y;
						countdownSprite.cameras = [camHUD];
						add(countdownSprite);
			
						tweenManager.tween(countdownSprite, {y: countdownSprite.y += 100, alpha: 0}, Conductor.getCrotchet(), {ease: FlxEase.cubeInOut, onComplete: function(twn:FlxTween){
								countdownSprite.destroy();
							}
						});
					}
				case 1:
					if(countdownSkin.info.second.audioPath != null){
						playSound(Paths.sound(countdownSkin.info.second.audioPath), 0.6);
					}
					if(countdownSkin.info.second.graphicPath != null){
						var countdownSprite:FlxSprite = new FlxSprite().loadGraphic(Paths.image(countdownSkin.info.second.graphicPath));
						countdownSprite.scrollFactor.set();
						countdownSprite.antialiasing = countdownSkin.info.second.antialiasing;
			
						countdownSprite.setGraphicSize(countdownSprite.width * countdownSkin.info.second.scale);
						countdownSprite.updateHitbox();
			
						countdownSprite.screenCenter();
						countdownSprite.x += countdownSkin.info.second.offset.x;
						countdownSprite.y += countdownSkin.info.second.offset.y;
						countdownSprite.cameras = [camHUD];
						add(countdownSprite);
			
						tweenManager.tween(countdownSprite, {y: countdownSprite.y += 100, alpha: 0}, Conductor.getCrotchet(), {ease: FlxEase.cubeInOut, onComplete: function(twn:FlxTween){
								countdownSprite.destroy();
							}
						});
					}
				case 2:
					if(countdownSkin.info.third.audioPath != null){
						playSound(Paths.sound(countdownSkin.info.third.audioPath), 0.6);
					}
					if(countdownSkin.info.third.graphicPath != null){
						var countdownSprite:FlxSprite = new FlxSprite().loadGraphic(Paths.image(countdownSkin.info.third.graphicPath));
						countdownSprite.scrollFactor.set();
						countdownSprite.antialiasing = countdownSkin.info.third.antialiasing;
			
						countdownSprite.setGraphicSize(countdownSprite.width * countdownSkin.info.third.scale);
						countdownSprite.updateHitbox();
			
						countdownSprite.screenCenter();
						countdownSprite.x += countdownSkin.info.third.offset.x;
						countdownSprite.y += countdownSkin.info.third.offset.y;
						countdownSprite.cameras = [camHUD];
						add(countdownSprite);
			
						tweenManager.tween(countdownSprite, {y: countdownSprite.y += 100, alpha: 0}, Conductor.getCrotchet(), {ease: FlxEase.cubeInOut, onComplete: function(twn:FlxTween){
								countdownSprite.destroy();
							}
						});
					}
				case 3:
					if(countdownSkin.info.fourth.audioPath != null){
						playSound(Paths.sound(countdownSkin.info.fourth.audioPath), 0.6);
					}
					if(countdownSkin.info.fourth.graphicPath != null){
						var countdownSprite:FlxSprite = new FlxSprite().loadGraphic(Paths.image(countdownSkin.info.fourth.graphicPath));
						countdownSprite.scrollFactor.set();
						countdownSprite.antialiasing = countdownSkin.info.fourth.antialiasing;
			
						countdownSprite.setGraphicSize(countdownSprite.width * countdownSkin.info.fourth.scale);
						countdownSprite.updateHitbox();
			
						countdownSprite.screenCenter();
						countdownSprite.x += countdownSkin.info.fourth.offset.x;
						countdownSprite.y += countdownSkin.info.fourth.offset.y;
						countdownSprite.cameras = [camHUD];
						add(countdownSprite);
			
						tweenManager.tween(countdownSprite, {y: countdownSprite.y += 100, alpha: 0}, Conductor.getCrotchet(), {ease: FlxEase.cubeInOut, onComplete: function(twn:FlxTween){
								countdownSprite.destroy();
							}
						});
					}
				case 4:
					startSong();
					
			}

			if(swagCounter < 4){
				for(script in scripts){ script.countdownBeat(swagCounter); }

				if(boyfriend.characterInfo.info.functions.countdownBeat != null){
					boyfriend.characterInfo.info.functions.countdownBeat(boyfriend, swagCounter);
				}
				if(dad.characterInfo.info.functions.countdownBeat != null){
					dad.characterInfo.info.functions.countdownBeat(dad, swagCounter);
				}
				if(gf.characterInfo.info.functions.countdownBeat != null){
					gf.characterInfo.info.functions.countdownBeat(gf, swagCounter);
				}
				
			}

			swagCounter++;
		}, 5);
	}

	public function instantStart():Void {
		inCutscene = false;
		startedCountdown = true;
		canPause = true;

		healthBar.visible = true;
		iconP1.visible = true;
		iconP2.visible = true;
		scoreTxt.visible = true;

		playStaticArrowEntrance(true);

		executeEventsAtStart();
		startSong();
	}

	function startSong():Void{
		if(songStarted){ return; }

		FlxG.sound.music.time = 0;
		FlxG.sound.music.volume = 1;
		FlxG.sound.music.play();
		FlxG.sound.music.onComplete = endSongCutsceneCheck;

		vocals.time = 0;
		vocals.play();

		if(vocalType == splitVocalTrack){
			vocalsOther.time = 0;
			vocalsOther.play();
		}

		Conductor.songPosition = 0;

		if(sectionStart){
			FlxG.sound.music.time = sectionStartTime;
			Conductor.songPosition = sectionStartTime;
			vocals.time = sectionStartTime;
			if(vocalType == splitVocalTrack){ vocalsOther.time = sectionStartTime; }
		}

		if(boyfriend.characterInfo.info.functions.songStart != null){
			boyfriend.characterInfo.info.functions.songStart(boyfriend);
		}
		if(dad.characterInfo.info.functions.songStart != null){
			dad.characterInfo.info.functions.songStart(dad);
		}
		if(gf.characterInfo.info.functions.songStart != null){
			gf.characterInfo.info.functions.songStart(gf);
		}
		for(script in scripts){ script.songStart(); }

		Conductor.countBeats = true;
		songStarted = true;
	}

	private function generateSong():Void {
		FlxG.sound.playMusic(Paths.inst(instSong != null ? instSong : chart.meta.song), 0, false);
		FlxG.sound.music.pause();

		switch(vocalType){
			case splitVocalTrack:
				vocals = new FlxSound().loadEmbedded(Paths.voices(chart.meta.song, "Player"));
				vocals.volume = 0;
				vocals.onComplete = function(){ vocals.volume = 0; }

				vocalsOther = new FlxSound().loadEmbedded(Paths.voices(chart.meta.song, "Opponent"));
				vocalsOther.volume = 0;
				vocalsOther.onComplete = function(){ vocalsOther.volume = 0; }
				vocalsOther.play().pause();
				vocalsOther.volume = 1;
				FlxG.sound.list.add(vocalsOther);

			case combinedVocalTrack:
				vocals = new FlxSound().loadEmbedded(Paths.voices(chart.meta.song));
				vocals.onComplete = function(){ vocals.volume = 0; }
				vocals.volume = 0;
				
			case noVocalTrack:
				vocals = new FlxSound();
				vocals.volume = 0;
		}

		vocals.play().pause();
		vocals.volume = 1;
		FlxG.sound.list.add(vocals);
		
		unspawnedNoteData = chart.notes.copy();
		var removeNotes:Array<NoteDefinition> = [];
		if(sectionStart){
			for(data in unspawnedNoteData){
				if(data.time < sectionStartTime){
					removeNotes.push(data);
				}
			}
			unspawnedNoteData = unspawnedNoteData.filter(function(data:NoteDefinition):Bool{
				return !removeNotes.contains(data);
			});
		}
		
		var preloadSplashList:Array<String> = [];
		var preloadCoverList:Array<String> = [];
		var checkedTagPrefixes:Array<String> = [];
		var checkedNoteSkins:Array<String> = [];

		//Preload note graphics and splash stuff so the game doesn't stutter while loading them for the first time mid-song.
		for(data in unspawnedNoteData){
			var prefix:String = data.tag.split(";")[0];
			if(!checkedTagPrefixes.contains(prefix)){
				checkedTagPrefixes.push(prefix);
				var noteSkinClassName:String = Note.defaultSkin;

				if(NoteType.types.exists(prefix)){
					noteSkinClassName = NoteType.types.get(prefix).skin;
				}

				if(ScriptableNoteSkin.listScriptClasses().contains("noteskins."+noteSkinClassName)){
					noteSkinClassName = "noteskins."+noteSkinClassName;
				}
				#if BACKWARD_COMPATIBILITY
				else if(ScriptableNoteSkin.listScriptClasses().contains(noteSkinClassName)){}
				#end
				else{ noteSkinClassName = "noteskins.Default"; }

				if(!checkedNoteSkins.contains(noteSkinClassName)){
					checkedNoteSkins.push(noteSkinClassName);
					var noteSkin:NoteSkinBase = ScriptableNoteSkin.scriptInit(noteSkinClassName);

					//Note Graphics
					if(noteSkin.info.path != null){
						Paths.image(noteSkin.info.path);
					}
					if(noteSkin.info.paths != null){
						for(path in noteSkin.info.paths){
							Paths.image(path);
						}
					}
					if(noteSkin.info.noteInfoList[0].pathOverride != null){
						Paths.image(noteSkin.info.noteInfoList[0].pathOverride);
					}
					if(noteSkin.info.noteInfoList[0].pathsOverride != null){
						for(path in noteSkin.info.noteInfoList[0].pathsOverride){
							Paths.image(path);
						}
					}
					if(noteSkin.info.noteInfoList[1].pathOverride != null){
						Paths.image(noteSkin.info.noteInfoList[1].pathOverride);
					}
					if(noteSkin.info.noteInfoList[1].pathsOverride != null){
						for(path in noteSkin.info.noteInfoList[1].pathsOverride){
							Paths.image(path);
						}
					}
					if(noteSkin.info.noteInfoList[2].pathOverride != null){
						Paths.image(noteSkin.info.noteInfoList[2].pathOverride);
					}
					if(noteSkin.info.noteInfoList[2].pathsOverride != null){
						for(path in noteSkin.info.noteInfoList[2].pathsOverride){
							Paths.image(path);
						}
					}
					if(noteSkin.info.noteInfoList[3].pathOverride != null){
						Paths.image(noteSkin.info.noteInfoList[3].pathOverride);
					}
					if(noteSkin.info.noteInfoList[3].pathsOverride != null){
						for(path in noteSkin.info.noteInfoList[3].pathsOverride){
							Paths.image(path);
						}
					}

					//Splash
					if(noteSkin.info.noteSplashOverride != null && !preloadSplashList.contains(noteSkin.info.noteSplashOverride)){
						preloadSplashList.push(noteSkin.info.noteSplashOverride);
					}
						
					//Hold Cover
					if(noteSkin.info.holdCoverOverride != null && !preloadCoverList.contains(noteSkin.info.holdCoverOverride)){
						preloadCoverList.push(noteSkin.info.holdCoverOverride);
					}
				}
			}
		}

		if(preloadSplashList.length > 0){
			for(splash in preloadSplashList){
				var preloadSplash = new NoteSplash(-2000, -2000, 0, false, splash);
			}
		}
		
		if(preloadCoverList.length > 0){
			var preloadCover = new NoteHoldCover(null, 0, preloadSplashList[0]);
			for(cover in preloadCoverList){
				if(cover != preloadCover.coverSkin){
					preloadCover.coverSkin = cover;
					preloadCover.loadSkin();
				}
			}
			preloadCover.destroy();
		}
	}

	function createNote(data:NoteDefinition):Void{
		var note:Note = notes.getFirstAvailable();

		if(note != null){
			note.revive();
			note.setup(data.time, data.direction, data.tag, data.player);
		}
		else{
			note = new Note(data.time, data.direction, data.tag, data.player);
		}
		
		setNoteFunctions(note);
		
		if(!notes.members.contains(note)){
			notes.add(note);
		}
		
		if(data.length > 0){
			var finalLength:Float = 0;
			for(l in 0...data.length){
				finalLength += Conductor.getStepCrotchetMs(data.time + finalLength);
			}
			
			var noteSustain:NoteSustain = noteSustains.getFirstAvailable();
			
			if(noteSustain != null){
				noteSustain.revive();
				noteSustain.setup(data.time, finalLength, data.direction, data.player, data.tag, note);
			}
			else{
				noteSustain = new NoteSustain(data.time, finalLength, data.direction, data.player, data.tag, note);
			}

			final scrollSpeed = (Config.scrollSpeedOverride > 0 ? Config.scrollSpeedOverride : FlxMath.roundDecimal(chart.meta.scroll, 2)) * (noteSustain.mustPress ? scrollSpeedMultiplierPlayer : scrollSpeedMultiplierOpponent);
			noteSustain.setSustainLength(scrollSpeed);
			setSustainFunctions(noteSustain);
			noteSustain.calculateMaxScore();
			note.sustain = noteSustain;

			if(!noteSustains.members.contains(noteSustain)){
				noteSustains.add(noteSustain);
			}
		}
	}

	function sortByNotes(obj1:Note, obj2:Note):Int{
		return FlxSort.byValues(FlxSort.ASCENDING, obj1.strumTime, obj2.strumTime);
	}

	function sortBySustains(obj1:NoteSustain, obj2:NoteSustain):Int{
		return FlxSort.byValues(FlxSort.ASCENDING, obj1.strumTime, obj2.strumTime);
	}

	function sortByEvents(obj1:EventDefinition, obj2:EventDefinition):Int{
		var r:Int = FlxSort.byValues(FlxSort.ASCENDING, obj1.time + (Events.ignoreOffsets.contains(obj1.tag.split(";")[0]) || obj1.time <= 0 ? 0 : Config.offset), obj2.time + (Events.ignoreOffsets.contains(obj2.tag.split(";")[0]) || obj2.time <= 0 ? 0 : Config.offset));
		return (r != 0) ? r : FlxSort.byValues(FlxSort.ASCENDING, obj1.lane, obj2.lane);
	}

	//player 1 is player, player 0 is opponent
	public function generateStaticArrows(player:Int, ?skin:String):Void{
		if(skin == null){ 
			if(player == 0){ skin = uiSkinNames.opponentNotes; }
			else{ skin = uiSkinNames.playerNotes; }
		}

		var hudNoteSkinName:String = skin;
		var hudNoteSkin:HudNoteSkinBase = new HudNoteSkinBase(hudNoteSkinName);

		var hudNoteSkinInfo = hudNoteSkin.info;

		var totalWidth:Float = 0;

		for (i in 0...4){
			var babyArrow:FlxSprite = new FlxSprite(i > 0 ? totalWidth + hudNoteSkinInfo.spacing : 0, strumLineVerticalPosition);

			switch(hudNoteSkinInfo.noteFrameLoadType){
				case sparrow:
					babyArrow.frames = Paths.getSparrowAtlas(hudNoteSkinInfo.notePath);
				//case packer:
				//	babyArrow.frames = Paths.getPackerAtlas(hudNoteSkinInfo.notePath);
				case load(fw, fh):
					babyArrow.loadGraphic(Paths.image(hudNoteSkinInfo.notePath), true, fw, fh);
				default:
					trace("not supported, sorry :[");
			}

			switch(hudNoteSkinInfo.arrowInfo[i].staticInfo.type){
				case prefix:
					babyArrow.animation.addByPrefix("static", hudNoteSkinInfo.arrowInfo[i].staticInfo.data.prefix, hudNoteSkinInfo.arrowInfo[i].staticInfo.data.framerate, true, hudNoteSkinInfo.arrowInfo[i].staticInfo.data.flipX, hudNoteSkinInfo.arrowInfo[i].staticInfo.data.flipY);
				case frame:
					babyArrow.animation.add("static", hudNoteSkinInfo.arrowInfo[i].staticInfo.data.frames, hudNoteSkinInfo.arrowInfo[i].staticInfo.data.framerate, true, hudNoteSkinInfo.arrowInfo[i].staticInfo.data.flipX, hudNoteSkinInfo.arrowInfo[i].staticInfo.data.flipY);
			}

			switch(hudNoteSkinInfo.arrowInfo[i].pressedInfo.type){
				case prefix:
					babyArrow.animation.addByPrefix("pressed", hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.prefix, hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.framerate, false, hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.flipX, hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.flipY);
				case frame:
					babyArrow.animation.add("pressed", hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.frames, hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.framerate, false, hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.flipX, hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.flipY);
			}

			switch(hudNoteSkinInfo.arrowInfo[i].confirmedInfo.type){
				case prefix:
					babyArrow.animation.addByPrefix("confirm", hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.prefix, hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.framerate, false, hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.flipX, hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.flipY);
				case frame:
					babyArrow.animation.add("confirm", hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.frames, hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.framerate, false, hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.flipX, hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.flipY);
			}

			babyArrow.scale.set(hudNoteSkinInfo.scale, hudNoteSkinInfo.scale);
			babyArrow.updateHitbox();
			babyArrow.antialiasing = hudNoteSkinInfo.antialiasing;

			var noteCover:NoteHoldCover = new NoteHoldCover(babyArrow, i, hudNoteSkinInfo.coverPath);
			noteCover.ID = i;
			NoteHoldCover.defaultSkin = hudNoteSkinInfo.coverPath;

			babyArrow.scrollFactor.set();

			babyArrow.ID = i;

			if(player == 1) {
				playerStrums.add(babyArrow);
				babyArrow.animation.onFinish.add(function(name:String){
					if(autoplay){
						if(name == "confirm"){
							babyArrow.animation.play("static", true);
						}
					}
				});
				playerCovers.add(noteCover);

			}
			else {
				enemyStrums.add(babyArrow);
				babyArrow.animation.onFinish.add(function(name:String){
					if(name == "confirm"){
						babyArrow.animation.play("static", true);
					}
				});
				enemyCovers.add(noteCover);
			}

			babyArrow.y -= babyArrow.height/2;
			babyArrow.alpha = 0;

			babyArrow.animation.onFrameChange.add(function(name:String, frame:Int, index:Int) {
				if(frame == 0){
					babyArrow.centerOffsets();
					switch(name){
						case "static":
							babyArrow.offset.x += hudNoteSkinInfo.arrowInfo[i].staticInfo.data.offset[0];
							babyArrow.offset.y += hudNoteSkinInfo.arrowInfo[i].staticInfo.data.offset[1];
						case "pressed":
							babyArrow.offset.x += hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.offset[0];
							babyArrow.offset.y += hudNoteSkinInfo.arrowInfo[i].pressedInfo.data.offset[1];
						case "confirm":
							babyArrow.offset.x += hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.offset[0];
							babyArrow.offset.y += hudNoteSkinInfo.arrowInfo[i].confirmedInfo.data.offset[1];
					}
				}
			});

			babyArrow.animation.play("static");

			totalWidth = babyArrow.x + babyArrow.width;
		}

		if(player == 1){
			//Prevents the game from lagging at first note splash.
			NoteSplash.skinName = hudNoteSkinInfo.splashClass;
			var preloadSplash = new NoteSplash(-2000, -2000, 0, true);

			if(!Config.centeredNotes && !forceCenteredNotes){
				playerStrums.forEach(function(arrow:FlxSprite){
					arrow.x += (1280/2) + (((1280/2) - totalWidth)/2);
				});
			}
			else{
				playerStrums.forEach(function(arrow:FlxSprite){
					arrow.x += ((1280 - totalWidth)/2);
				});
			}
		}
		else{
			if(!Config.centeredNotes && !forceCenteredNotes){
				enemyStrums.forEach(function(arrow:FlxSprite){
					arrow.x += ((1280/2) - totalWidth)/2;
				});
			}
			else{
				enemyStrums.forEach(function(arrow:FlxSprite){
					arrow.x -= 1280;
				});
			}
		}
	}

	public function playStaticArrowEntrance(instant:Bool = false):Void{
		if(!instant){
			for(i in 0...playerStrums.members.length){
				playerStrums.members[i].y -= 10;
				playerStrums.members[i].alpha = 0;
				tweenManager.tween(playerStrums.members[i], {y: playerStrums.members[i].y + 10, alpha: 1}, 1, {ease: FlxEase.circOut, startDelay: 0.5 + (0.2 * i)});
			}
			for(i in 0...enemyStrums.members.length){
				enemyStrums.members[i].y -= 10;
				enemyStrums.members[i].alpha = 0;
				tweenManager.tween(enemyStrums.members[i], {y: enemyStrums.members[i].y + 10, alpha: 1}, 1, {ease: FlxEase.circOut, startDelay: 0.5 + (0.2 * i)});
			}
		}
		else{
			for(i in 0...playerStrums.members.length){
				playerStrums.members[i].alpha = 1;
			}
			for(i in 0...enemyStrums.members.length){
				enemyStrums.members[i].alpha = 1;
			}
		}
	}

	public function generateComboPopup(?skin:String):Void{
		if(skin == null){ skin = uiSkinNames.comboPopup; }

		var comboPopupSkin:ComboPopupSkinBase = new ComboPopupSkinBase(skin);

		comboUI = new ComboPopup(boyfriend.x + boyfriend.worldPopupOffset.x, boyfriend.y + boyfriend.worldPopupOffset.y,
			comboPopupSkin.info.ratingsInfo,
			comboPopupSkin.info.numbersInfo,
			comboPopupSkin.info.breakInfo
		);

		if(Config.comboType == 1){

			comboUI.cameras = [camHUD];
			comboUI.setPosition(0, 0);
			comboUI.scrollFactor.set(0, 0);
			comboUI.accelScale = 0.3;
			comboUI.velocityScale = 0.3;
			comboUI.limitSprites = true;

			if(!Config.downscroll){
				comboUI.ratingInfo.position.set(844, 580);
				comboUI.numberInfo.position.set(340, 505);
				comboUI.comboBreakInfo.position.set(400, 535);
			}
			else{
				comboUI.ratingInfo.position.set(844, 150);
				comboUI.numberInfo.position.set(340, 125);
				comboUI.comboBreakInfo.position.set(400, 165);
			}

			comboUI.ratingInfo.scale *= comboPopupSkin.info.ratingsHudScaleMultiply;
			comboUI.numberInfo.scale *= comboPopupSkin.info.numbersHudScaleMultiply;
			comboUI.comboBreakInfo.scale *= comboPopupSkin.info.breakHudScaleMultiply;
		}

		if(Config.comboType < 2){
			comboUiGroup.add(comboUI);
		}
	}

	public function regenerateUiSkin(skin:String):Void{
		comboUiGroup.forEachAlive(function(comboPopup){
			comboUiGroup.remove(comboPopup);
			comboPopup.destroy();
		});
		comboUiGroup.clear();
		
		playerStrums.forEachAlive(function(strum){
			playerStrums.remove(strum);
			strum.destroy();
		});
		playerStrums.clear();

		playerCovers.forEachAlive(function(cover){
			playerCovers.remove(cover);
			cover.destroy();
		});
		playerCovers.clear();

		enemyStrums.forEachAlive(function(strum){
			enemyStrums.remove(strum);
			strum.destroy();
		});
		enemyStrums.clear();

		enemyCovers.forEachAlive(function(cover){
			enemyCovers.remove(cover);
			cover.destroy();
		});
		enemyCovers.clear();

		generateStaticArrows(0, skin);
		generateStaticArrows(1, skin);
		playStaticArrowEntrance(true);
		generateComboPopup(skin);
	}

	override function openSubState(SubState:FlxSubState){
		if(paused){
			tweenManager.active = false;
			pauseSongPlayback();
			if (startTimer != null && !startTimer.finished){
				startTimer.active = false;
			}

			for(sound in managedSounds){
				if(sound != null && sound.playing){
					sound.pause();
				}
			}
		}

		super.openSubState(SubState);
	}

	override function closeSubState(){
		if(paused){
			if(songStarted){
				resyncVocals();
			}

			if (startTimer != null && !startTimer.finished){
				startTimer.active = true;
			}

			for(sound in managedSounds){
				if(sound != null && !sound.playing){
					sound.resume();
				}
			}
			
			tweenManager.active = true;
			paused = false;
		}

		setBoyfriendInvuln(1/60);

		super.closeSubState();
	}

	function resyncVocals():Void {
		vocals.pause();
		FlxG.sound.music.play();
		Conductor.songPosition = FlxG.sound.music.time;
		if (Conductor.songPosition <= vocals.length){
			vocals.time = Conductor.songPosition;
			vocals.play();
		}

		if(vocalType == splitVocalTrack){
			vocalsOther.pause();
			if (Conductor.songPosition <= vocalsOther.length){
				vocalsOther.time = Conductor.songPosition;
				vocalsOther.play();
			}
		}

		resyncWindow = RESYNC_WINDOW_FINAL;
	}

	public function pauseSongPlayback():Void {
		if(FlxG.sound.music != null){
			FlxG.sound.music.pause();
			vocals.pause();
			if(vocalType == splitVocalTrack){ vocalsOther.pause(); }
		}
	}

	public function resumeSongPlayback():Void {
		if(FlxG.sound.music != null){
			FlxG.sound.music.play();
			vocals.play();
			if(vocalType == splitVocalTrack){ vocalsOther.play(); }
		}
	}

	override public function update(elapsed:Float) {
		if(invulnTime > 0){
			invulnTime -= elapsed;
			if(invulnTime <= 0){
				invuln = false;
			}
		}

		if(missTime > 0){
			missTime -= elapsed;
			if(missTime <= 0){
				canHit = false;
			}
		}

		if(resyncWindow < RESYNC_WINDOW_FINAL && FlxG.sound.music.playing && songStarted){
			resyncWindow += (RESYNC_WINDOW_FINAL - RESYNC_WINDOW_INITIAL) * elapsed;
			if(resyncWindow > RESYNC_WINDOW_FINAL){ resyncWindow = RESYNC_WINDOW_FINAL; }
		}

		keyCheck();

		if (!inCutscene && !songEnded){
		 	if(!autoplay){
		 		keyShit();
			}
		 	else if(allowPlayerInput){
				keyShitAuto();
		 	}
		}
		
		if(FlxG.keys.pressed.SHIFT && FlxG.keys.justPressed.TAB && !isStoryMode){
			autoplay = !autoplay;
			preventScoreSaving = true;
		}

		updateAccuracy();

		if(songStats.score != previouslyTrackedSongStats.score || 
			songStats.accuracy != previouslyTrackedSongStats.accuracy || 
			songStats.missCount != previouslyTrackedSongStats.missCount || 
			songStats.comboBreakCount != previouslyTrackedSongStats.comboBreakCount){
			updateScoreText();
			previouslyTrackedSongStats = Reflect.copy(songStats);
		}

		stage.updateTheUpdateGroup(elapsed);
		for(script in scripts){ script.update(elapsed); }

		if(Binds.justPressed("pause") && !paused && canPause){
			paused = true;
			openPauseScreen();
		}

		if(Binds.justPressed("chartEditor") && !isStoryMode){
			paused = true;
			persistentUpdate = false;
			PlayState.instance.tweenManager.active = false;
			PlayState.instance.timerManager.active = false;

			final songPosition:Float = (sectionStart && !songStarted) ? sectionStartTime : Conductor.songPosition;

			switchState(new ChartingState(songPosition), false);
			sectionStart = false;

			if(instSong != null){
				overrideInsturmental = instSong;
			}

			FlxG.sound.music.pause();
			vocals.pause();
			if(vocalType == splitVocalTrack){ vocalsOther.pause(); }
		}

		if(Binds.justPressed("polymodReload") && !isStoryMode){
			paused = true;
			persistentUpdate = false;
			PlayState.instance.tweenManager.active = false;
			PlayState.instance.timerManager.active = false;

			FlxG.sound.music.pause();
			vocals.pause();
			if(vocalType == splitVocalTrack){ vocalsOther.pause(); }
			if(instSong != null){ overrideInsturmental = instSong; }
			keepFromChartEditor = true;
			
			PolymodHandler.reload(false);
			customTransOut = new InstantTransition();
			ImageCache.refreshLocal();
			switchState(new PlayState());
		}

		if(health > 2){ health = 2; }

		if(healthLerp != health){
			//Designed to be roughly equivalent to Utils.fpsAdjustedLerp(healthLerp, health, 0.07, 600),
			//which is roughly equivalent to Utils.fpsAdjustedLerpOld(healthLerp, health, 0.7) at the performance I got when I implemented the smoother health bar.
			healthLerp = Utils.fpsAdjustedLerp(healthLerp, health, 0.516, 60, true);
		}

		healthBarShader.setPercentBasedOnHealth(healthLerp);

		//Health Icons
		iconP1.x = healthBar.x + healthBarShader.borderSize + ((healthBar.width-(healthBarShader.borderSize*2)) * (1 - (healthLerp / 2))) - (iconP1.xOffset);
		iconP1.y = healthBar.y + (healthBar.height/2) - (iconP1.height / 2) + iconP1.yOffset;
		iconP1.region = (healthLerp/2);
		
		iconP2.x = healthBar.x + healthBarShader.borderSize + ((healthBar.width-(healthBarShader.borderSize*2)) * (1 - (healthLerp / 2))) - (iconP2.width - iconP2.xOffset);
		iconP2.y = healthBar.y + (healthBar.height/2) - (iconP2.height / 2) + iconP2.yOffset;
		iconP2.region = 1-(healthLerp/2);

		if(Binds.justPressed("offsetEditor") && !isStoryMode){
			sectionStart = false;

			if(FlxG.keys.pressed.SHIFT){
				switchState(new AnimationEditor(chart.meta.player), false);
			}
			else if(FlxG.keys.pressed.CONTROL){
				switchState(new AnimationEditor(chart.meta.speaker), false);
			}
			else{
				switchState(new AnimationEditor(chart.meta.opponent), false);
			}
		}

		if(songPlaybackSpeed != FlxG.sound.music.pitch){
			FlxG.sound.music.pitch = songPlaybackSpeed;
			vocals.pitch = songPlaybackSpeed;
			if(vocalType == splitVocalTrack){ vocalsOther.pitch = songPlaybackSpeed; }
		}

		if(!songStarted){
			if(startedCountdown){
				Conductor.songPosition += FlxG.elapsed * 1000;
			}
		}
		else if(!paused){
			if(previousReportedSongTime != FlxG.sound.music.time){
				Conductor.songPosition = FlxG.sound.music.time;
				//Failsafe to make sure that the onComplete actually runs because sometimes it would just not run sometimes when I was doing stuff with the song playback speed.
				if(Utils.inRange(previousReportedSongTime, FlxG.sound.music.length, 1000) && !Utils.inRange(Conductor.songPosition, FlxG.sound.music.length, 1000) && !songEnded){ FlxG.sound.music.onComplete(); }
				previousReportedSongTime = FlxG.sound.music.time;
			}
			else{
				Conductor.songPosition += FlxG.elapsed * 1000 * songPlaybackSpeed;
			}

			var removeFromEvents:Array<EventDefinition> = [];
			for(event in eventList){
				var prefix = event.tag.split(";")[0];
				var eventTime = event.time + (Events.ignoreOffsets.contains(prefix) || event.time <= 0 ? 0 : Config.offset);
				if(eventTime < 0) { eventTime = 0; }
				if(eventTime > Conductor.songPosition){ break; }
				else{
					executeEvent(event.tag);
					removeFromEvents.push(event);
				}
			}
			for(event in removeFromEvents){
				eventList.remove(event);
			}
		}

		if(!dad.isSinging && !boyfriend.isSinging && !returnedToCenter){
			returnedToCenter = true;
			changeCamOffset(0, 0);
		}
		if(dad.isSinging || boyfriend.isSinging){
			returnedToCenter = false;
		}

		camFollowFinal.setPosition(camFollow.x + camFollowOffset.x + camFollowShake.x + stage.globalCameraOffset.x, camFollow.y + camFollowOffset.y + camFollowShake.y + stage.globalCameraOffset.y);

		if(!inVideoCutscene){
			camGame.zoom = defaultCamZoom + camGameZoomAdjust;
		}

		// RESET = Quick Game Over Screen
		if(Binds.justPressed("killbind") && songStarted && canDie){
			health = 0;
		}

		if(health <= 0){ 
			health = 0;
			if(canDie){ gameOver(); }
		}
		if(deathCharacterOverride != null){ deathCharacterOverride = null; }

		if(startedCountdown){
			updateNote();
			opponentNoteCheck();
		}

		sustainCheck(elapsed);

		#if debug
		if (FlxG.keys.justPressed.ONE)
			endSongCutsceneCheck();
		#end

		//Alternate icon easter egg thing. Official support. Cool.
		if(FlxG.keys.justPressed.NINE && (boyfriend.characterInfo.info.extraData.exists("alternateIcon") || dad.characterInfo.info.extraData.exists("alternateIcon"))){
			if(!showingAlternateIcons){
				if(boyfriend.characterInfo.info.extraData.exists("alternateIcon")){
					iconP1.setIconCharacter(boyfriend.characterInfo.info.extraData.get("alternateIcon"));
				}
				if(dad.characterInfo.info.extraData.exists("alternateIcon")){
					iconP2.setIconCharacter(dad.characterInfo.info.extraData.get("alternateIcon"));
				}
			}
			else{
				iconP1.setIconCharacter(boyfriend.iconName);
				iconP2.setIconCharacter(dad.iconName);
			}
			showingAlternateIcons = !showingAlternateIcons;
		}
		
		leftPress = false;
		leftRelease = false;
		downPress = false;
		downRelease = false;
		upPress = false;
		upRelease = false;
		rightPress = false;
		rightRelease = false;

		super.update(elapsed);
	}

	public dynamic function openPauseScreen(automatic:Bool = false):Void{
		openSubState(new PauseSubState(!automatic));
	}

	function gameOver(?character:String):Void{
		if(character == null){
			if(deathCharacterOverride == null){
				character = boyfriend.deathCharacter;
			}
			else{
				character = deathCharacterOverride;
			}
		}

		paused = true;

		Conductor.onStepHit.remove(onStep);
		Conductor.onBeatHit.remove(onBeat);

		vocals.stop();
		if(vocalType == splitVocalTrack){
			vocalsOther.stop();
		}
		FlxG.sound.music.stop();

		camGame.filters = [];
		camOverlay.filters = [];
		camHUD.filters = [];
		sectionStart = false;

		openGameOver(character);
	}

	public dynamic function openGameOver(character:String):Void{
		openSubState(new GameOverSubState(boyfriend, camFollowFinal.x, camFollowFinal.y, camGame.zoom, character));
	}

	function updateNote(){
		//Create new notes.
		var createdNote:Bool = false;
		while(unspawnedNoteData.length > 0 && unspawnedNoteData[0].time - NOTE_SPAWN_AHEAD_TIME <= Conductor.songPosition){
			createNote(unspawnedNoteData[0]);
			unspawnedNoteData.splice(0, 1);
			createdNote = true;
		}
		if(createdNote){
			sortNotes();
			sortSustains();
		}
		
		//Update note positions.
		notes.forEachAlive(function(note:Note){
			final targetStrum:FlxSprite = note.mustPress ? (playerStrums.members[Math.floor(Math.abs(note.direction))]) : (enemyStrums.members[Math.floor(Math.abs(note.direction))]);
			final scrollSpeed:Float = (Config.scrollSpeedOverride > 0 ? Config.scrollSpeedOverride : FlxMath.roundDecimal(chart.meta.scroll, 2)) * (note.mustPress ? scrollSpeedMultiplierPlayer : scrollSpeedMultiplierOpponent);

			if(Config.downscroll){
				note.y = (targetStrum.y + (Conductor.songPosition - note.strumTime) * (Note.SCROLL_SPEED_MULTIPLIER * scrollSpeed)) - note.yOffset;
			}
			else {
				note.y = (targetStrum.y - (Conductor.songPosition - note.strumTime) * (Note.SCROLL_SPEED_MULTIPLIER * scrollSpeed)) + note.yOffset;
			}

			note.x = targetStrum.x + note.xOffset;

			note.updateCanHit(Conductor.songPosition, songPlaybackSpeed);

			if(note.tooLate){
				if(!note.didTooLateAction){
					noteMiss(note);
					if(note.sustain != null){
						note.sustain.countSustain = note.countNoteFunction(note);
						note.sustain.breakComboOnDrop = note.breakComboFunction(note);
						dropSustain(note.sustain, false);
					}
					note.didTooLateAction = true;
				}
			}

			var disappearPosition:Float = (Config.downscroll ? (770) : (-50 - note.height));
			if(note.sustain != null){ disappearPosition += note.sustain.height * (Config.downscroll ? 1 : -1); }
			if((Config.downscroll ? (note.y > disappearPosition) : (note.y < disappearPosition)) && (note.didTooLateAction || note.wasGoodHit)){
				if(note.sustain != null){ sustainsToDestroy.push(note.sustain); }
				note.kill();
			}

		});

		noteSustains.forEachAlive(function(noteSustain:NoteSustain){
			final targetStrum:FlxSprite = noteSustain.mustPress ? (playerStrums.members[Math.floor(Math.abs(noteSustain.direction))]) : (enemyStrums.members[Math.floor(Math.abs(noteSustain.direction))]);
			final scrollSpeed:Float = (Config.scrollSpeedOverride > 0 ? Config.scrollSpeedOverride : FlxMath.roundDecimal(chart.meta.scroll, 2)) * (noteSustain.mustPress ? scrollSpeedMultiplierPlayer : scrollSpeedMultiplierOpponent);

			if(Config.downscroll){
				noteSustain.y = (targetStrum.y + targetStrum.height/2) + ((Conductor.songPosition - noteSustain.strumTime) * (Note.SCROLL_SPEED_MULTIPLIER * scrollSpeed)) - noteSustain.yOffset;
				noteSustain.y -= noteSustain.height;

				//Clip to strumline.
				if(noteSustain.started){
					if(noteSustain.clipRect == null){ noteSustain.clipRect = FlxRect.get(); }
					noteSustain.clipRect.set(0, 0, noteSustain.frameWidth, (targetStrum.y + targetStrum.height/2 - noteSustain.y)/noteSustain.scale.y);
				}
			}
			else{
				noteSustain.y = (targetStrum.y + targetStrum.height/2) - ((Conductor.songPosition - noteSustain.strumTime) * (Note.SCROLL_SPEED_MULTIPLIER * scrollSpeed)) + noteSustain.yOffset;

				//Clip to strumline.
				if(noteSustain.started){
					if(noteSustain.clipRect == null){ noteSustain.clipRect = FlxRect.get(); }
					noteSustain.clipRect.set(0, (targetStrum.y + targetStrum.height/2 - noteSustain.y)/noteSustain.scale.y, noteSustain.frameWidth, noteSustain.frameHeight - (targetStrum.y + targetStrum.height/2 - noteSustain.y)/noteSustain.scale.y);
				}
			}

			noteSustain.x = targetStrum.x + (targetStrum.width/2) - (noteSustain.width/2) + noteSustain.xOffset;
		});
	}

	function opponentNoteCheck(){
		opponentNotesInRange = [false, false, false, false];
		notes.forEachAlive(function(daNote:Note){

			if(!opponentNotesInRange[daNote.direction] && daNote.inRange && !daNote.mustPress){ opponentNotesInRange[daNote.direction] = true; }

			if (!daNote.mustPress && daNote.canBeHit && !daNote.wasGoodHit && !daNote.autoplayIgnore){
				daNote.wasGoodHit = true;
				if(daNote.sustain != null){ startSustain(daNote.sustain); }

				enemyStrums.members[daNote.direction].animation.play("confirm", true);

				switch(vocalType){
					case splitVocalTrack:
						if(canChangeVocalVolume){ vocalsOther.volume = 1; }
					case combinedVocalTrack:
						if(canChangeVocalVolume){ vocals.volume = 1;}
					default:
				}

				if(dad.characterInfo.info.functions.noteHit != null){
					dad.characterInfo.info.functions.noteHit(dad, daNote);
				}
				for(script in scripts){ script.noteHit(dad, daNote); }

				daNote.hitCallback(daNote, dad);
					
				daNote.kill();
			}
		});
	}

	function endSongCutsceneCheck():Void{
		stopMusic();

		if(boyfriend.characterInfo.info.functions.songEnd != null){
			boyfriend.characterInfo.info.functions.songEnd(boyfriend);
		}
		if(dad.characterInfo.info.functions.songEnd != null){
			dad.characterInfo.info.functions.songEnd(dad);
		}
		if(gf.characterInfo.info.functions.songEnd != null){
			gf.characterInfo.info.functions.songEnd(gf);
		}
		for(script in scripts){ script.songEnd(); }

		if(endCutscene != null){
			add(endCutscene);
			inCutscene = true;
			inEndingCutscene = true;
			endCutscene.start();
		}
		else{
			endSong();
		}

		canPause = false;
	}

	function stopMusic():Void{
		FlxG.sound.music.volume = 0;
		FlxG.sound.music.pause();
		vocals.volume = 0;
		vocals.pause();
		if(vocalType == splitVocalTrack) { 
			vocalsOther.volume = 0; 
			vocalsOther.pause();
		}
		Conductor.countBeats = false;
	}

	public function endSong():Void{
		if(songEnded){ return; }

		stopMusic();
		inEndingCutscene = false;

		if(isStoryMode){
			storyPlaylist.remove(storyPlaylist[0]);

			if (!preventScoreSaving){
				Highscore.saveScore(chart.meta.song, songStats.score, songStats.accuracy, storyDifficulty, Highscore.calculateRank(songStats));
				weekStats.score += songStats.score;
				if(songStats.highestCombo > weekStats.highestCombo) {weekStats.highestCombo = songStats.highestCombo;}
				weekStats.accuracy += songStats.accuracy;
				weekStats.sickCount += songStats.sickCount;
				weekStats.goodCount += songStats.goodCount;
				weekStats.badCount += songStats.badCount;
				weekStats.shitCount += songStats.shitCount;
				weekStats.susCount += songStats.susCount;
				weekStats.missCount += songStats.missCount;
				weekStats.comboBreakCount += songStats.comboBreakCount;
			}

			if(storyPlaylist.length <= 0){ //End of week.
				StoryMenuState.fromPlayState = true;
				sectionStart = false;

				weekStats.accuracy / StoryMenuState.weekList[storyWeek].songs.length;

				var songSaveStuff:SaveInfo = null;
				if(!preventScoreSaving){
					songSaveStuff = {
						song: null,
						week: StoryMenuState.weekList[storyWeek].id,
						diff: storyDifficulty
					}
				}
				var weekName:String = StoryMenuState.weekList[storyWeek].name;

				ImageCache.forceClearOnTransition = true;
				switchState(resolveCompletedLocation(songSaveStuff));
			}
			else{ //Next song in week.
				setupSong(PlayState.storyPlaylist[0], storyDifficulty, true);
				FlxG.sound.music.stop();

				ImageCache.refreshLocal();
				switchState(new PlayState());
			}
		}
		else{ //End Freeplay song.
			if(!fromChartEditor){
				sectionStart = false;
	
				var songSaveStuff:SaveInfo = null;
				if(!preventScoreSaving){
					songSaveStuff = {
						song: chart.meta.song,
						week: null,
						diff: storyDifficulty
					}
				}
				ImageCache.forceClearOnTransition = true;
				switchState(resolveCompletedLocation(songSaveStuff));
			}
			else{ //Return to the chart editor after finishing a song from the chart editor.
				switchState(new ChartingState(), false);
				sectionStart = false;
			}
		}

		songEnded = true;
	}

	public function returnToMenu():Void{
		ImageCache.forceClearOnTransition = true;
		switchState(resolveReturnToMenuLocation());
	}

	public dynamic function resolveReturnToMenuLocation():FlxState{
		switch(returnLocation){
			case "story":
				return new StoryMenuState();
			case "freeplay":
				return new FreeplayState(fromSongExit);
		}
		return new MainMenuState();
	}

	public dynamic function resolveCompletedLocation(saveInfo:SaveInfo):FlxState{
		switch(returnLocation){
			case "story":
				return new ResultsState(weekStats, StoryMenuState.weekList[storyWeek].name, boyfriend.characterInfo.info.resultsCharacter, saveInfo, StoryMenuState.weekList[storyWeek].stickerSet);
			case "freeplay":
				return new ResultsState(songStats, metadata.name, boyfriend.characterInfo.info.resultsCharacter, saveInfo);
		}
		return new MainMenuState();
	}

	private function popUpScore(note:Note):Void{
		switch(note.rating){
			case "sick":
				if(note.countNoteFunction(note)){ songStats.sickCount++; }
				if(Config.noteSplashType >= 1 && Config.noteSplashType < 4){
					createNoteSplash(note);
				}
			case "good":
				if(note.countNoteFunction(note)){ songStats.goodCount++; }
			case "bad":
				if(note.countNoteFunction(note)){ songStats.badCount++; }
				comboBreak();
			case "shit":
				if(note.countNoteFunction(note)){ songStats.shitCount++; }
				comboBreak();
		}

		ratingPopup(note.rating);

		if(combo >= minCombo){ comboPopup(combo); }
	}

	private function createNoteSplash(note:Note){
		var noteSplash:NoteSplash;
		if(note.mustPress){
			noteSplash = new NoteSplash(playerStrums.members[note.direction].getMidpoint().x, playerStrums.members[note.direction].getMidpoint().y, note.direction, false, note.noteSplashOverride);
		}
		else{
			noteSplash = new NoteSplash(enemyStrums.members[note.direction].getMidpoint().x, enemyStrums.members[note.direction].getMidpoint().y, note.direction, false, note.noteSplashOverride);
		}
		noteSplash.cameras = [camHUD];
		add(noteSplash);
	}

	private function startHoldCover(noteSustain:NoteSustain){
		if(noteSustain.mustPress){
			if((noteSustain.holdCoverOverride == null && playerCovers.members[noteSustain.direction].coverSkin != NoteHoldCover.defaultSkin) || (noteSustain.holdCoverOverride != null && playerCovers.members[noteSustain.direction].coverSkin != noteSustain.holdCoverOverride)){
				playerCovers.members[noteSustain.direction].coverSkin = noteSustain.holdCoverOverride == null ? NoteHoldCover.defaultSkin : noteSustain.holdCoverOverride;
				playerCovers.members[noteSustain.direction].loadSkin();
			}
			playerCovers.members[noteSustain.direction].start();
		}
		else{
			if((noteSustain.holdCoverOverride == null && enemyCovers.members[noteSustain.direction].coverSkin != NoteHoldCover.defaultSkin) || (noteSustain.holdCoverOverride != null && enemyCovers.members[noteSustain.direction].coverSkin != noteSustain.holdCoverOverride)){
				enemyCovers.members[noteSustain.direction].coverSkin = noteSustain.holdCoverOverride == null ? NoteHoldCover.defaultSkin : noteSustain.holdCoverOverride;
				enemyCovers.members[noteSustain.direction].loadSkin();
			}
			enemyCovers.members[noteSustain.direction].start();
		}
	}

	private function keyCheck():Void{
		upTime = (Binds.pressed("gameplayUp") && allowPlayerInput) ? upTime + 1 : 0;
		downTime = (Binds.pressed("gameplayDown") && allowPlayerInput) ? downTime + 1 : 0;
		leftTime = (Binds.pressed("gameplayLeft") && allowPlayerInput) ? leftTime + 1 : 0;
		rightTime = (Binds.pressed("gameplayRight") && allowPlayerInput) ? rightTime + 1 : 0;

		upPress = upTime == 1;
		downPress = downTime == 1;
		leftPress = leftTime == 1;
		rightPress = rightTime == 1;

		upRelease = upHold && upTime == 0;
		downRelease = downHold && downTime == 0;
		leftRelease = leftHold && leftTime == 0;
		rightRelease = rightHold && rightTime == 0;

		upHold = upTime > 0;
		downHold = downTime > 0;
		leftHold = leftTime > 0;
		rightHold = rightTime > 0;

		/*THE FUNNY 4AM CODE! [bro what was i doin????]
		trace((leftHold?(leftPress?"^":"|"):(leftRelease?"^":" "))+(downHold?(downPress?"^":"|"):(downRelease?"^":" "))+(upHold?(upPress?"^":"|"):(upRelease?"^":" "))+(rightHold?(rightPress?"^":"|"):(rightRelease?"^":" ")));
		I should probably remove this from the code because it literally serves no purpose, but I'm gonna keep it in because I think it's funny.
		It just sorta prints 4 lines in the console that look like the arrows being pressed. Looks something like this:
		====
		^  | 
		| ^|
		| |^
		^ |
		====*/
	}

	private function keyShit():Void{
		var controlArray:Array<Bool> = [leftPress, downPress, upPress, rightPress];

		playerNotesInRange = [false, false, false, false];
		notes.forEachAlive(function(daNote:Note){
			if(!playerNotesInRange[daNote.direction] && daNote.inRange && daNote.mustPress){playerNotesInRange[daNote.direction] = true;}
		});

		if((upPress || rightPress || downPress || leftPress)){
			var possibleNotes:Array<Note> = [];
			var directionsAccounted:Array<Bool> = [false,false,false,false];
			var ignoreList:Array<Bool> = [false, false, false, false];

			notes.forEachAlive(function(daNote:Note){
				if(daNote.canBeHit && daNote.mustPress && !daNote.tooLate && !daNote.wasGoodHit) {
					possibleNotes.push(daNote);
					ignoreList[daNote.direction] = true;

					if(Config.ghostTapType == 1){
						setCanMiss();
					}
				}
			});

			possibleNotes.sort((a, b) -> FlxSort.byValues(FlxSort.ASCENDING, a.strumTime, b.strumTime));

			if(possibleNotes.length > 0 && !forceMissNextNote){
				for(i in 0...possibleNotes.length){
					if(controlArray[possibleNotes[i].direction] && !directionsAccounted[possibleNotes[i].direction]){
						goodNoteHit(possibleNotes[i]);
						directionsAccounted[possibleNotes[i].direction] = true;
					}
				}
				for(i in 0...4){
					if(!ignoreList[i] && controlArray[i]){
						badNoteCheck(i);
					}
				}
			}
			else{
				badNoteCheck();
			}
		}

		if(boyfriend.holdTimer > Conductor.getStepCrotchet() * boyfriend.stepsUntilRelease && !upHold && !downHold && !rightHold && !leftHold && boyfriend.canAutoAnim && ((boyfriend.characterInfo.info.characterPropertyOverrides.preventShortIdle != null ? boyfriend.characterInfo.info.characterPropertyOverrides.preventShortIdle : Character.PREVENT_SHORT_IDLE) ? !anyPlayerNoteInRange : true)){
			if(boyfriend.isSinging){
				if((boyfriend.characterInfo.info.characterPropertyOverrides.useIdleEnd != null ? boyfriend.characterInfo.info.characterPropertyOverrides.useIdleEnd : Character.USE_IDLE_END)){ 
					boyfriend.idleEnd();
				}
				else{ 
					boyfriend.dance();
					boyfriend.danceLockout = true;
				}
			}	
		}

		playerStrums.forEach(function(spr:FlxSprite){
			switch (spr.ID){
				case 2:
					if (upPress && spr.animation.curAnim.name != "confirm"){
						spr.animation.play("pressed");
					}
					if (!upHold){
						spr.animation.play("static");
					}
				case 3:
					if (rightPress && spr.animation.curAnim.name != "confirm"){
						spr.animation.play("pressed");
					}
					if (!rightHold){
						spr.animation.play("static");
					}
				case 1:
					if (downPress && spr.animation.curAnim.name != "confirm"){
						spr.animation.play("pressed");
					}
					if (!downHold){
						spr.animation.play("static");
					}
				case 0:
					if (leftPress && spr.animation.curAnim.name != "confirm"){
						spr.animation.play("pressed");
					}
					if (!leftHold){
						spr.animation.play("static");
					}
			}

		});
	}

	private function keyShitAuto():Void{
		var hitNotes:Array<Note> = [];

		playerNotesInRange = [false, false, false, false];

		notes.forEachAlive(function(daNote:Note){
			if(!playerNotesInRange[daNote.direction] && daNote.inRange && daNote.mustPress){ playerNotesInRange[daNote.direction] = true; }

			if (!forceMissNextNote && !daNote.wasGoodHit && daNote.mustPress && daNote.strumTime < Conductor.songPosition + Scoring.PERFECT_SCORE_THRESHOLD && !daNote.autoplayIgnore){
				hitNotes.push(daNote);
			}
		});

		if(boyfriend.holdTimer > Conductor.getStepCrotchet() * boyfriend.stepsUntilRelease && boyfriend.canAutoAnim && ((boyfriend.characterInfo.info.characterPropertyOverrides.preventShortIdle != null ? boyfriend.characterInfo.info.characterPropertyOverrides.preventShortIdle : Character.PREVENT_SHORT_IDLE) ? !anyPlayerNoteInRange : true)){
			if(boyfriend.isSinging){
				if((boyfriend.characterInfo.info.characterPropertyOverrides.useIdleEnd != null ? boyfriend.characterInfo.info.characterPropertyOverrides.useIdleEnd : Character.USE_IDLE_END)){ 
					boyfriend.idleEnd();
				}
				else{ 
					boyfriend.dance();
					boyfriend.danceLockout = true;
				}
			}
		}

		for(x in hitNotes){
			goodNoteHit(x);
		}
	}

	private function sustainCheck(elapsed:Float):Void{
		for(sustain in activeSustains){
			sustain.stepTimer += elapsed;

			if(sustain.mustPress){
				if(sustain.stepTimer > Conductor.getStepCrotchet()){ //Every step during the hold.
					hitSustainStep(sustain);
				}

				if(!autoplay){ //Player input.
					var keyDown:Bool = false;

					switch(sustain.direction){
						case 0: keyDown = leftHold;
						case 1: keyDown = downHold;
						case 2: keyDown = upHold;
						case 3: keyDown = rightHold;
					}

					if(Conductor.songPosition >= (sustain.strumTime + sustain.length) - (NoteSustain.SAFE_DROP_TIME * songPlaybackSpeed)){
						sustainsToDestroy.push(sustain);
						playerCovers.members[sustain.direction].end(true);
						hitSustainStep(sustain, true);
						if(sustain.countSustain){ songStats.susCount++; }
					}
					else if(!keyDown){
						dropSustain(sustain);
						playerCovers.members[sustain.direction].end(false);
					}
				}
				else{ //Autoplay
					if(Conductor.songPosition >= (sustain.strumTime + sustain.length) - (NoteSustain.SAFE_DROP_TIME * songPlaybackSpeed)){
						sustainsToDestroy.push(sustain);
						playerCovers.members[sustain.direction].end(true);
						hitSustainStep(sustain, true);
						if(sustain.countSustain){ songStats.susCount++; }
					}
					else if(sustain.autoplayIgnore || !allowPlayerInput){
						dropSustain(sustain);
						playerCovers.members[sustain.direction].end(false);
					}
				}
			}
			else{ //Opponent.
				if(sustain.stepTimer > Conductor.getStepCrotchet()){ //Every step during the hold.
					hitSustainStep(sustain);
				}

				if(Conductor.songPosition >= sustain.strumTime + sustain.length){
					sustainsToDestroy.push(sustain);
					enemyCovers.members[sustain.direction].end(false);
					hitSustainStep(sustain, true);
				}
			}
		}
		for(sustain in sustainsToDestroy){
			activeSustains.remove(sustain);
			sustain.kill();
		}
		sustainsToDestroy = [];
	}

	private var sustainsToDestroy:Array<NoteSustain> = [];

	private function startSustain(sustain:NoteSustain):Void{
		sustain.started = true;
		activeSustains.push(sustain);
		startHoldCover(sustain);
	}

	private function hitSustainStep(sustain:NoteSustain, finished:Bool = false){
		sustain.stepTimer = 0;
		if(sustain.mustPress){
			playerStrums.members[sustain.direction].animation.play("confirm", true);

			if(sustain.countSustain){
				if(canChangeVocalVolume){ vocals.volume = 1; }
			}

			//Make sure the note can never give more than the max allowed score and when completed it gives the rest of the score if it wasn't given out already.
			var scoreToGive:Int = Std.int(Math.min(Math.max(0, sustain.maxScore - sustain.scoreGiven), sustain.scoringFunction(sustain) * Conductor.getStepCrotchet()));
			if(finished){ scoreToGive = Std.int(Math.max(0, sustain.maxScore - sustain.scoreGiven)); }
			songStats.score += scoreToGive;
			sustain.scoreGiven += scoreToGive;

			adjustHealthWithModifier(sustain.healingFunction(sustain) * Conductor.getStepCrotchet());

			if(boyfriend.characterInfo.info.functions.sustainHit != null){
				boyfriend.characterInfo.info.functions.sustainHit(boyfriend, sustain);
			}
			for(script in scripts){ script.sustainHit(boyfriend, sustain); }

			sustain.hitCallback(sustain, boyfriend);
		}
		else{
			enemyStrums.members[sustain.direction].animation.play("confirm", true);

			if(dad.characterInfo.info.functions.sustainHit != null){
				dad.characterInfo.info.functions.sustainHit(dad, sustain);
			}
			for(script in scripts){ script.sustainHit(dad, sustain); }

			sustain.hitCallback(sustain, dad);
		}
	}
	
	private function dropSustain(sustain:NoteSustain, destroy:Bool = true):Void{
		if(!songStarted){ return; } //Skip

		if(sustain.mustPress){
			if(sustain.breakComboOnDrop){
				comboBreak();
				if(boyfriend.missSounds.length > 0){ playMissSound(); }
				if(canChangeVocalVolume){ vocals.volume = 0; }
			}
			
			if(sustain.started){
				var percentCompleted:Float = Math.max(0, Conductor.songPosition - sustain.strumTime)/sustain.length;
				songStats.score += Std.int(sustain.penaltyFunction(sustain) * (sustain.length/1000) * (1-percentCompleted));
				adjustHealthWithModifier(sustain.damageFunction(sustain) * (sustain.length/1000) * (1-percentCompleted));
			}
			else{
				songStats.score += Std.int(sustain.penaltyFunction(sustain) * (sustain.length/1000));
				adjustHealthWithModifier(sustain.damageFunction(sustain) * (sustain.length/1000));
			}
	
			if(boyfriend.characterInfo.info.functions.sustainMiss != null){
				boyfriend.characterInfo.info.functions.sustainMiss(boyfriend, sustain, sustain.breakComboOnDrop);
			}
			for(script in scripts){ script.sustainMiss(boyfriend, sustain, sustain.breakComboOnDrop); }

			sustain.missCallback(sustain, boyfriend);
		}
		else{
			if(dad.characterInfo.info.functions.sustainMiss != null){
				dad.characterInfo.info.functions.sustainMiss(dad, sustain, sustain.breakComboOnDrop);
			}
			for(script in scripts){ script.sustainMiss(dad, sustain, sustain.breakComboOnDrop); }

			sustain.missCallback(sustain, dad);
		}

		if(destroy){
			sustainsToDestroy.push(sustain);
		}
	}

	function noteMiss(note:Note):Void{
		if(!songStarted){ return; }

		final causeComboBreak:Bool = note.breakComboFunction(note);

		if(note.mustPress){
			if(Main.launchArguments.flippy_mode) { System.exit(0); }

			if(causeComboBreak){
				comboBreak();
				songStats.missCount++;
				if(boyfriend.missSounds.length > 0){ playMissSound(); }
				if(canChangeVocalVolume){ vocals.volume = 0; }
			}

			songStats.score += note.penaltyFunction(note);
			adjustHealthWithModifier(note.damageFunction(note));

			forceMissNextNote = false;

			if(boyfriend.characterInfo.info.functions.noteMiss != null){
				boyfriend.characterInfo.info.functions.noteMiss(boyfriend, note, causeComboBreak);
			}
			for(script in scripts){ script.noteMiss(boyfriend, note, causeComboBreak); }

			note.missCallback(note, boyfriend);
		}
		else{
			if(dad.characterInfo.info.functions.noteMiss != null){
				dad.characterInfo.info.functions.noteMiss(dad, note, causeComboBreak);
			}
			for(script in scripts){ script.noteMiss(dad, note, causeComboBreak); }
			
			note.missCallback(note, dad);
		}
	}

	function noteMissWrongPress(direction:Int = 1):Void{
		if(songStarted){
			songStats.score += Scoring.WRONG_PRESS_PENALTY;
			if(boyfriend.missSounds.length > 0){ playMissSound(); }
			defaultNoteMiss(direction, boyfriend);
			adjustHealthWithModifier(Scoring.WRONG_TAP_DAMAGE_AMOUNT);
			setBoyfriendInvuln(4/60);

			if(boyfriend.characterInfo.info.functions.wrongPress != null){
				boyfriend.characterInfo.info.functions.wrongPress(boyfriend, direction);
			}
			for(script in scripts){ script.wrongPress(direction); }
		}
	}

	function playMissSound():Void{
		if(missNoteSound == null){
			missNoteSound = new FlxSound();
			missNoteSound.autoDestroy = false;
			FlxG.sound.list.add(missNoteSound);
			managedSounds.push(missNoteSound);
		}
		if(missNoteSound.playing){ missNoteSound.stop(); }
		missNoteSound.loadEmbedded(Paths.sound(boyfriend.missSounds[FlxG.random.int(0, boyfriend.missSounds.length-1)]), false);
		missNoteSound.volume = boyfriend.missSoundVolume;
		missNoteSound.play();
	}

	function badNoteCheck(direction:Int = -1){
		if((Config.ghostTapType == 0 || canHit) && !invuln){
			if (leftPress && (direction == -1 || direction == 0))
				noteMissWrongPress(0);
			else if (upPress && (direction == -1 || direction == 2))
				noteMissWrongPress(2);
			else if (rightPress && (direction == -1 || direction == 3))
				noteMissWrongPress(3);
			else if (downPress && (direction == -1 || direction == 1))
				noteMissWrongPress(1);
		}
	}

	function setBoyfriendInvuln(time:Float = 5/60){
		if(time > invulnTime){
			invulnTime = time;
			invuln = true;
		}
	}

	function setCanMiss(time:Float = 10/60){
		if(time > missTime){
			missTime = time;
			canHit = true;
		}
		
	}

	function goodNoteHit(note:Note):Void{
		if(!note.wasGoodHit){
			combo++;

			note.timing = Math.abs(note.strumTime - Conductor.songPosition);
			note.rating = Scoring.rateNote(note.timing, note.hitRegion, songPlaybackSpeed);
			songStats.score += note.scoringFunction(note);

			popUpScore(note);

			if(gf.hasAnimation("combo" + combo)){ gf.playAnim("combo" + combo); }
			if(combo > songStats.highestCombo) { songStats.highestCombo = combo; }

			adjustHealthWithModifier(note.healingFunction(note));

			playerStrums.members[note.direction].animation.play("confirm", true);

			note.wasGoodHit = true;

			if(note.countNoteFunction(note)){
				if(canChangeVocalVolume){ vocals.volume = 1; }
			}

			if(note.sustain != null){
				note.sustain.countSustain = note.countNoteFunction(note);
				note.sustain.breakComboOnDrop = note.breakComboFunction(note);
				startSustain(note.sustain);
			}

			if(boyfriend.characterInfo.info.functions.noteHit != null){
				boyfriend.characterInfo.info.functions.noteHit(boyfriend, note);
			}
			for(script in scripts){ script.noteHit(boyfriend, note); }

			note.hitCallback(note, boyfriend);

			note.kill();
		}
	}

	static final RESYNC_WINDOW_INITIAL:Float = 12.5;
	static final RESYNC_WINDOW_FINAL:Float = 25;
	var resyncWindow:Float = RESYNC_WINDOW_INITIAL;

	override function stepHit(){
		super.stepHit();

		if(!songStarted){ return; }

		if((Math.abs(FlxG.sound.music.time - (Conductor.songPosition)) > (resyncWindow * songPlaybackSpeed) || (vocalType != noVocalTrack && Math.abs(vocals.time - (Conductor.songPosition)) > (resyncWindow * songPlaybackSpeed))) && FlxG.sound.music.playing){
			resyncVocals();
		}

		if(vocalType == splitVocalTrack){
			if((Math.abs(vocalsOther.time - (Conductor.songPosition)) > (resyncWindow * songPlaybackSpeed)) && FlxG.sound.music.playing){
				resyncVocals();
			}
		}

		boyfriend.step(curStep);
		dad.step(curStep);
		gf.step(curStep);
		notes.forEachAlive(function(note:Note){ note.step(curStep); });
		noteSustains.forEachAlive(function(sustain:NoteSustain){ sustain.step(curStep); });
		for(script in scripts){ script.step(curStep); }
	}

	override function beatHit(){
		super.beatHit();

		managedSounds = managedSounds.filter(function(sound:FlxSound):Bool{ return sound != null; });

		if(!songStarted){ return; }

		if(camBopFrequency > 0 && (curBeat - camBopOffset) % camBopFrequency == 0 && autoCamBop){
			uiBop();
		}

		if(iconBopFrequency > 0 && (curBeat - iconBopOffset) % iconBopFrequency == 0){
			iconP1.bop(defaultIconBopScale, defaultIconBopTime, defaultIconBopEase, tweenManager);
			iconP2.bop(defaultIconBopScale, defaultIconBopTime, defaultIconBopEase, tweenManager);
		}

		if(
			(gfBopEvery > 0 && 
			(curBeat - gfBopOffset) % gfBopEvery == 0) && 
			gf.canAutoAnim && 
			(gf.curAnim.contains("sing") || gf.idleSequence.contains(gf.curAnim) || gf.timeInCurrentAnimation > 1/24)){
				gf.dance();
		}

		if(
			(dadBopEvery > 0 && 
			(curBeat - dadBopOffset) % dadBopEvery == 0) && 
			dad.canAutoAnim && dad.holdTimer == 0 && 
			!dad.isSinging && 
			((dad.characterInfo.info.characterPropertyOverrides.preventShortIdle != null ? dad.characterInfo.info.characterPropertyOverrides.preventShortIdle : Character.PREVENT_SHORT_IDLE) ? !anyOpponentNoteInRange : true) && 
			(dad.curAnim.contains("sing") || dad.idleSequence.contains(dad.curAnim) || dad.timeInCurrentAnimation > 1/24)){
				dad.dance();
		}

		if(
			(bfBopEvery > 0 && 
			(curBeat - bfBopOffset) % bfBopEvery == 0) && 
			boyfriend.canAutoAnim && 
			!boyfriend.isSinging && 
			((boyfriend.characterInfo.info.characterPropertyOverrides.preventShortIdle != null ? boyfriend.characterInfo.info.characterPropertyOverrides.preventShortIdle : Character.PREVENT_SHORT_IDLE) ? !anyPlayerNoteInRange : true) && 
			(boyfriend.curAnim.contains("sing") || boyfriend.idleSequence.contains(boyfriend.curAnim) || boyfriend.timeInCurrentAnimation > 1/24)){
				boyfriend.dance();
		}

		boyfriend.beat(curBeat);
		dad.beat(curBeat);
		gf.beat(curBeat);
		notes.forEachAlive(function(note:Note){ note.beat(curBeat); });
		noteSustains.forEachAlive(function(sustain:NoteSustain){ sustain.beat(curBeat); });
		for(script in scripts){ script.beat(curBeat); }
	}

	public function executeEvent(tag:String):Void{
		var prefix = tag.split(";")[0];

		if(Events.events.exists(prefix)){
			Events.events.get(prefix).eventFunction(tag);
		}
		else if(stage.events.exists(prefix)){
			stage.events.get(prefix)(tag);
		}
		else{
			trace("No event found for: " + tag);
		}
	}

	public function preprocessEvent(tag:String):Void{
		var prefix = tag.split(";")[0];
		if(Events.events.exists(prefix) && Events.events.get(prefix).preprocessFunction != null){
			Events.events.get(prefix).preprocessFunction(tag);
		}
		else if(stage.preprocessEvents.exists(prefix)){
			stage.preprocessEvents.get(prefix)(tag);
		}
	}

	public function defaultNoteHit(note:Note, character:Character):Void{
		if(character.canAutoAnim){
			if(characterShouldPlayAnimation(note, character)){
				switch(note.direction){
					case 0:
						character.singAnim("singLEFT", true);
					case 1:
						character.singAnim("singDOWN", true);
					case 2:
						character.singAnim("singUP", true);
					case 3:
						character.singAnim("singRIGHT", true);
				}
			}
			character.holdTimer = 0;
		}
		getExtraCamMovement(note);
	}

	public function defaultNoteMiss(note:Dynamic, character:Character):Void{
		var direction:Int = -1;
		if(note is Int){ direction = note; }
		else{ direction = note.direction; }
		if(character.canAutoAnim){
			switch(direction){
				case 0:
					character.singAnim("singLEFTmiss", true);
				case 1:
					character.singAnim("singDOWNmiss", true);
				case 2:
					character.singAnim("singUPmiss", true);
				case 3:
					character.singAnim("singRIGHTmiss", true);
			}
		}
	}

	public function defaultNoteScoring(note:Note):Int{
		return Scoring.defaultScoreNote(note.timing);
	}

	public function defaultNoteHealing(note:Note):Float{
		switch(note.rating){
			case "sick":
				return Scoring.SICK_HEAL_AMOUNT;
			case "good":
				return Scoring.GOOD_HEAL_AMOUNT;
			case "bad":
				return Scoring.BAD_HEAL_AMOUNT;
			case "shit":
				return Scoring.SHIT_HEAL_AMOUNT;
		}
		return 0;
	}

	public function defaultSustainHit(note:NoteSustain, character:Character):Void{
		if(character.canAutoAnim){
			if(characterShouldPlayAnimation(note, character)){
				switch(note.direction){
					case 0:
						character.singAnim("singLEFT", true);
					case 1:
						character.singAnim("singDOWN", true);
					case 2:
						character.singAnim("singUP", true);
					case 3:
						character.singAnim("singRIGHT", true);
				}
			}
			character.holdTimer = 0;
		}
	}

	public function defaultSustainMiss(note:NoteSustain, character:Character):Void{
		if(character.canAutoAnim){
			switch(note.direction){
				case 0:
					character.singAnim("singLEFTmiss", true);
				case 1:
					character.singAnim("singDOWNmiss", true);
				case 2:
					character.singAnim("singUPmiss", true);
				case 3:
					character.singAnim("singRIGHTmiss", true);
			}
		}
	}

	function setNoteFunctions(note:Note):Void{
		if(NoteType.types.exists(note.typePrefix)){
			var noteType:NoteTypeDefinition = NoteType.types.get(note.typePrefix);

			if(noteType.noteHit != null){ note.hitCallback = noteType.noteHit; }
			else{ note.hitCallback = defaultNoteHit; }

			if(noteType.noteMiss != null){ note.missCallback = noteType.noteMiss; }
			else{ note.missCallback = defaultNoteMiss; }

			if(noteType.scoring.scoring != null){
				if(Reflect.isFunction(noteType.scoring.scoring)){
					note.scoringFunction = noteType.scoring.scoring;
				}
				else{
					note.scoringFunction = function(note:Note):Int{ return Std.int(noteType.scoring.scoring); };
				}
			}
			else{ note.scoringFunction = defaultNoteScoring; }

			if(noteType.scoring.healing != null){
				if(Reflect.isFunction(noteType.scoring.healing)){
					note.healingFunction = noteType.scoring.healing;
				}
				else{
					note.healingFunction = function(note:Note):Float{ return noteType.scoring.healing; };
				}
			}
			else{ note.healingFunction = defaultNoteHealing; }

			if(noteType.scoring.penalty != null){
				if(Reflect.isFunction(noteType.scoring.penalty)){
					note.penaltyFunction = noteType.scoring.penalty;
				}
				else{
					note.penaltyFunction = function(note:Note):Int{ return Std.int(noteType.scoring.penalty); };
				}
			}
			else{ note.penaltyFunction = function(note:Note):Int{ return Scoring.MISS_PENALTY; }; }
			
			if(noteType.scoring.damage != null){
				if(Reflect.isFunction(noteType.scoring.damage)){
					note.damageFunction = noteType.scoring.damage;
				}
				else{
					note.damageFunction = function(note:Note):Float{ return noteType.scoring.damage; };
				}
			}
			else{ note.damageFunction = function(note:Note):Float{ return Scoring.MISS_DAMAGE_AMOUNT; }; }

			if(noteType.scoring.countHit != null){
				if(Reflect.isFunction(noteType.scoring.countHit)){
					note.countNoteFunction = noteType.scoring.countHit;
				}
				else{
					note.countNoteFunction = function(note:Note):Bool{ return noteType.scoring.countHit; };
				}
			}
			else{ note.countNoteFunction = function(note:Note):Bool{ return true; }; }

			if(noteType.scoring.countMiss != null){
				if(Reflect.isFunction(noteType.scoring.countMiss)){
					note.breakComboFunction = noteType.scoring.countMiss;
				}
				else{
					note.breakComboFunction = function(note:Note):Bool{ return noteType.scoring.countMiss; };
				}
			}
			else{ note.breakComboFunction = function(note:Note):Bool{ return true; }; }

			if(noteType.scoring.autoplayIgnore != null){ note.autoplayIgnore = noteType.scoring.autoplayIgnore; }
			else{ note.autoplayIgnore = false; }
		}
		else{
			note.hitCallback = defaultNoteHit;
			note.missCallback = defaultNoteMiss;
			note.scoringFunction = defaultNoteScoring;
			note.healingFunction = defaultNoteHealing;
			note.penaltyFunction = function(note:Note):Int{ return Scoring.MISS_PENALTY; };
			note.damageFunction = function(note:Note):Float{ return Scoring.MISS_DAMAGE_AMOUNT; };
			note.countNoteFunction = function(note:Note):Bool{ return true; };
			note.breakComboFunction = function(note:Note):Bool{ return true; };
			note.autoplayIgnore = false;
		}
	}

	function setSustainFunctions(noteSustain:NoteSustain):Void{
		if(NoteType.types.exists(noteSustain.typePrefix)){
			var noteType:NoteTypeDefinition = NoteType.types.get(noteSustain.typePrefix);

			if(noteType.sustainHit != null){ noteSustain.hitCallback = noteType.sustainHit; }
			else{ noteSustain.hitCallback = defaultSustainHit; }

			if(noteType.sustainMiss != null){ noteSustain.missCallback = noteType.sustainMiss; }
			else{ noteSustain.missCallback = defaultSustainMiss; }

			if(noteType.scoring.sustainScoring != null){
				if(Reflect.isFunction(noteType.scoring.sustainScoring)){
					noteSustain.scoringFunction = noteType.scoring.sustainScoring;
				}
				else{
					noteSustain.scoringFunction = function(sustain:NoteSustain):Int{ return Std.int(noteType.scoring.sustainScoring); };
				}
			}
			else{ noteSustain.scoringFunction = function(sustain:NoteSustain):Int{ return Scoring.HOLD_SCORE_PER_SECOND; }; }

			if(noteType.scoring.sustainHealing != null){
				if(Reflect.isFunction(noteType.scoring.sustainHealing)){
					noteSustain.healingFunction = noteType.scoring.sustainHealing;
				}
				else{
					noteSustain.healingFunction = function(sustain:NoteSustain):Float{ return noteType.scoring.sustainHealing; };
				}
			}
			else{ noteSustain.healingFunction = function(sustain:NoteSustain):Float{ return Scoring.HOLD_HEAL_AMOUNT_PER_SECOND; }; }

			if(noteType.scoring.sustainPenalty != null){
				if(Reflect.isFunction(noteType.scoring.sustainPenalty)){
					noteSustain.penaltyFunction = noteType.scoring.sustainPenalty;
				}
				else{
					noteSustain.penaltyFunction = function(sustain:NoteSustain):Int{ return Std.int(noteType.scoring.sustainPenalty); };
				}
			}
			else{ noteSustain.penaltyFunction = function(sustain:NoteSustain):Int{ return Scoring.HOLD_DROP_PENALTY_PER_SECOND; }; }
			
			if(noteType.scoring.sustainDamage != null){
				if(Reflect.isFunction(noteType.scoring.sustainDamage)){
					noteSustain.damageFunction = noteType.scoring.sustainDamage;
				}
				else{
					noteSustain.damageFunction = function(sustain:NoteSustain):Float{ return noteType.scoring.sustainDamage; };
				}
			}
			else{ noteSustain.damageFunction = function(sustain:NoteSustain):Float{ return Scoring.HOLD_DROP_DMAMGE_PER_SECOND; }; }

			if(noteType.scoring.autoplayIgnore != null){ noteSustain.autoplayIgnore = noteType.scoring.autoplayIgnore; }
			else{ noteSustain.autoplayIgnore = false; }
		}
		else{
			noteSustain.hitCallback = defaultSustainHit;
			noteSustain.missCallback = defaultSustainMiss;
			noteSustain.scoringFunction = function(sustain:NoteSustain):Int{ return Scoring.HOLD_SCORE_PER_SECOND; };
			noteSustain.healingFunction = function(sustain:NoteSustain):Float{ return Scoring.HOLD_HEAL_AMOUNT_PER_SECOND; };
			noteSustain.penaltyFunction = function(sustain:NoteSustain):Int{ return Scoring.HOLD_DROP_PENALTY_PER_SECOND; };
			noteSustain.damageFunction = function(sustain:NoteSustain):Float{ return Scoring.HOLD_DROP_DMAMGE_PER_SECOND; };
			noteSustain.countSustain = true;
			noteSustain.breakComboOnDrop = true;
			noteSustain.autoplayIgnore = false;
		}
	}

	//Moved to a separate function and out of note check so the hit callback function will be run every note hit and not just when the animation is supposed to play.
	public inline static function characterShouldPlayAnimation(note:OneOfTwo<Note, NoteSustain>, character:Character):Bool{
		if(note is Note){
			return ((character.characterInfo.info.characterPropertyOverrides.preventShortSing != null ? character.characterInfo.info.characterPropertyOverrides.preventShortSing : Character.PREVENT_SHORT_SING) ? !Utils.inRange(character.lastSingTime, Conductor.songPosition, (character.characterInfo.info.characterPropertyOverrides.shortSingTolerence != null ? character.characterInfo.info.characterPropertyOverrides.shortSingTolerence : Character.SHORT_SING_TOLERENCE)) : true);
		}
		return ((character.characterInfo.info.characterPropertyOverrides.loopAnimOnHold != null ? character.characterInfo.info.characterPropertyOverrides.loopAnimOnHold : Character.LOOP_ANIM_ON_HOLD) ? ((character.characterInfo.info.characterPropertyOverrides.holdLoopWait != null ? character.characterInfo.info.characterPropertyOverrides.holdLoopWait : Character.HOLD_LOOP_WAIT) ? (!character.isSinging || (character.timeInCurrentAnimation >= (3/24) || character.curAnimFinishedOrLooping())) : true) : false)
			&& ((character.characterInfo.info.characterPropertyOverrides.preventShortSing != null ? character.characterInfo.info.characterPropertyOverrides.preventShortSing : Character.PREVENT_SHORT_SING) ? !Utils.inRange(character.lastSingTime, Conductor.songPosition, (character.characterInfo.info.characterPropertyOverrides.shortSingTolerence != null ? character.characterInfo.info.characterPropertyOverrides.shortSingTolerence : Character.SHORT_SING_TOLERENCE)) : true);
	}

	var bfOnTop:Bool = true;
	public function setBfOnTop():Void{
		if(bfOnTop){ return; }
		bfOnTop = true;
		characterLayer.remove(boyfriend, true);
		characterLayer.remove(dad, true);
		characterLayer.add(dad);
		characterLayer.add(boyfriend);
	}
	public function setOppOnTop():Void{
		if(!bfOnTop){ return; }
		bfOnTop = false;
		characterLayer.remove(boyfriend, true);
		characterLayer.remove(dad, true);
		characterLayer.add(boyfriend);
		characterLayer.add(dad);
	}

	public function getExtraCamMovement(note:Note):Void{
		switch (note.direction){
			case 0:
				changeCamOffset(-1 * camOffsetAmount, 0);
			case 1:
				changeCamOffset(0, camOffsetAmount);
			case 2:
				changeCamOffset(0, -1 * camOffsetAmount);
			case 3:
				changeCamOffset(camOffsetAmount, 0);
		}
	}

	public function camFocusOpponent(?offsetX:Float = 0, ?offsetY:Float = 0, ?_time:Null<Float>, ?_ease:Null<flixel.tweens.EaseFunction>){
		if(_time == null){_time = defaultCameraTime;}
		if(_ease == null){_ease = defaultCameraEase;}
		
		var pos = getOpponentFocusPosition();
		camMove(pos.x + offsetX, pos.y + offsetY, _time, _ease, "dad");
		changeCamOffset(0, 0);
	}

	private var _opponentFocusPosition:FlxPoint;
	public function getOpponentFocusPosition():FlxPoint{
		_opponentFocusPosition ??= new FlxPoint();

		if(!stage.useStaticStageCameras){
			_opponentFocusPosition.set(dad.getMidpoint().x + dad.focusOffset.x + stage.dadCameraOffset.x, dad.getMidpoint().y + dad.focusOffset.y + stage.dadCameraOffset.y);
		}
		else{
			_opponentFocusPosition.set(stage.staticDadCamera.x + stage.dadCameraOffset.x, stage.staticDadCamera.y + stage.dadCameraOffset.y);
		}

		return _opponentFocusPosition;
	}

	public function camFocusBF(?offsetX:Float = 0, ?offsetY:Float = 0, ?_time:Null<Float>, ?_ease:Null<flixel.tweens.EaseFunction>){
		if(_time == null){_time = defaultCameraTime;}
		if(_ease == null){_ease = defaultCameraEase;}

		var pos = getBfFocusPosition();
		camMove(pos.x + offsetX, pos.y + offsetY, _time, _ease, "bf");
		changeCamOffset(0, 0);
	}

	private var _bfFocusPosition:FlxPoint;
	public function getBfFocusPosition():FlxPoint{
		_bfFocusPosition ??= new FlxPoint();

		if(!stage.useStaticStageCameras){
			_bfFocusPosition.set(boyfriend.getMidpoint().x + boyfriend.focusOffset.x + stage.bfCameraOffset.x, boyfriend.getMidpoint().y + boyfriend.focusOffset.y + stage.bfCameraOffset.y);
		}
		else{
			_bfFocusPosition.set(stage.staticBfCamera.x + stage.bfCameraOffset.x, stage.staticBfCamera.y + stage.bfCameraOffset.y);
		}

		return _bfFocusPosition;
	}

	#if BACKWARD_COMPATIBILITY public inline function getBfFocusPostion():FlxPoint{ return getBfFocusPosition(); } #end //dude...

	public function camFocusGF(?offsetX:Float = 0, ?offsetY:Float = 0, ?_time:Null<Float>, ?_ease:Null<flixel.tweens.EaseFunction>){
		if(_time == null){_time = defaultCameraTime;}
		if(_ease == null){_ease = defaultCameraEase;}

		var pos = getGfFocusPosition();
		camMove(pos.x + offsetX, pos.y + offsetY, _time, _ease, "gf");
		changeCamOffset(0, 0);
	}

	private var _gfFocusPosition:FlxPoint;
	public function getGfFocusPosition():FlxPoint{
		_gfFocusPosition ??= new FlxPoint();

		if(!stage.useStaticStageCameras){
			_gfFocusPosition.set(gf.getMidpoint().x + gf.focusOffset.x + stage.gfCameraOffset.x, gf.getMidpoint().y + gf.focusOffset.y + stage.gfCameraOffset.y);
		}
		else{
			_gfFocusPosition.set(stage.staticGfCamera.x + stage.gfCameraOffset.x, stage.staticGfCamera.y + stage.gfCameraOffset.y);
		}

		return _gfFocusPosition;
	}

	public function camMove(_x:Float, _y:Float, _time:Float, ?_ease:Null<flixel.tweens.EaseFunction>, ?_focus:String = "", ?_onComplete:Null<TweenCallback> = null):Void{
		if(_onComplete == null){ _onComplete = function(tween:FlxTween){}; }

		_time /= songPlaybackSpeed;

		camTween.cancel();
		if(_time > 0){
			camTween = tweenManager.tween(camFollow, {x: _x, y: _y}, _time, {ease: _ease, onComplete: _onComplete});
		}
		else{
			camFollow.set(_x, _y);
		}
		
		camFocus = _focus;
	}

	public function camChangeZoom(_zoom:Float, _time:Float, ?_ease:Null<flixel.tweens.EaseFunction>, ?_onComplete:Null<TweenCallback> = null):Void{
		if(_onComplete == null){ _onComplete = function(tween:FlxTween){}; }

		_time /= songPlaybackSpeed;

		camZoomTween.cancel();
		if(_time > 0){
			camZoomTween = tweenManager.tween(this, {defaultCamZoom: _zoom}, _time, {ease: _ease, onComplete: _onComplete});
		}
		else{
			defaultCamZoom = _zoom;
		}
	}

	public function camChangeZoomAdjust(_zoom:Float, _time:Float, ?_ease:Null<flixel.tweens.EaseFunction>, ?_onComplete:Null<TweenCallback> = null):Void{
		if(_onComplete == null){ _onComplete = function(tween:FlxTween){}; }

		_time /= songPlaybackSpeed;

		camZoomAdjustTween.cancel();
		if(_time > 0){
			camZoomAdjustTween = tweenManager.tween(this, {camGameZoomAdjust: _zoom}, _time, {ease: _ease, onComplete: _onComplete});
		}
		else{
			camGameZoomAdjust = _zoom;
		}
	}

	public function uiChangeZoom(_zoom:Float, _time:Float, ?_ease:Null<flixel.tweens.EaseFunction>, ?_onComplete:Null<TweenCallback> = null):Void{
		if(_onComplete == null){ _onComplete = function(tween:FlxTween){}; }

		_time /= songPlaybackSpeed;

		uiZoomTween.cancel();
		if(_time > 0){
			uiZoomTween = tweenManager.tween(camHUD, {zoom: _zoom}, _time, {ease: _ease, onComplete: _onComplete});
		}
		else{
			camHUD.zoom = _zoom;
		}
	}

	public function uiBop(_camZoom:Float = 0.0175, _uiZoom:Float = 0.03, _time:Float = 0.8, ?_ease:Null<flixel.tweens.EaseFunction>){
		if(Config.camBopAmount == 2){ return; }
		else if(Config.camBopAmount == 1){
			_camZoom /= 2;
			_uiZoom /= 2;
		}

		_camZoom *= camBopIntensity;
		_uiZoom *= camBopIntensity;

		if(_ease == null){ _ease = FlxEase.quintOut; }

		if(autoZoom){
			camZoomAdjustTween.cancel();
			camGameZoomAdjust = _camZoom;
			camChangeZoomAdjust(0, _time, _ease);
		}

		if(autoUi){
			uiZoomTween.cancel();
			camHUD.zoom = 1 + _uiZoom;
			uiChangeZoom(1, _time, _ease);
		}
	}

	public function changeCamOffset(_x:Float, _y:Float, ?_time:Null<Float>, ?_ease:Null<flixel.tweens.EaseFunction>){
		if(!Config.extraCamMovement){ return; } //Don't allow for extra camera offsets if it's disabled in the config.

		if(_time == null){ _time = defaultCameraOffsetTime; }
		if(_ease == null){ _ease = defaultCameraOffsetEase; }

		_time /= songPlaybackSpeed;

		offsetTween.cancel();
		if(_time > 0){
			offsetTween = tweenManager.tween(camFollowOffset, {x: _x, y: _y}, _time, {ease: _ease});
		}
		else{
			camFollowOffset.set(_x, _y);
		}
	}

	public function startCamShake(_intensity:Float, ?_period:Float = 1/24, ?_ease:Null<flixel.tweens.EaseFunction>, ?_notFirstCall:Bool = false){
		if(_ease == null){ _ease = FlxEase.linear; }
		if(_period < 1/60){ _period = 1/60; }

		shakeTween.cancel();
		if(!_notFirstCall){ shakeReturnTween.cancel(); }
		shakeTween = tweenManager.tween(camFollowShake, {x: FlxG.random.float(-1, 1) * _intensity * 1280, y: FlxG.random.float(-1, 1) * _intensity * 720}, _period, {ease: _ease, onComplete: function(t){
			startCamShake(_intensity, _period, _ease, true);
		}});
	}

	public function endCamShake(?_time:Float = 1/24, ?_ease:Null<flixel.tweens.EaseFunction>, ?_startDelay:Float = 0){
		if(_ease == null){ _ease = FlxEase.linear; }
		if(_time < 1/60){ _time = 1/60; }

		shakeReturnTween.cancel();
		shakeReturnTween = tweenManager.tween(camFollowShake, {x: 0, y: 0}, _time, {ease: _ease, startDelay: _startDelay, onStart: function(t) {
			shakeTween.cancel();
		}});
	}

	public function camShake(_intensity:Float, ?_period:Float = 1/24, ?_time:Float = 1, ?_returnTime:Null<Float>, ?_ease:Null<flixel.tweens.EaseFunction>):Void{
		if(_returnTime == null){ _returnTime = _period; }
		startCamShake(_intensity, _period, _ease);
		endCamShake(_returnTime, _ease, _time);
	}

	public function setScrollSpeedMultiplierOpponent(_value:Float, _time:Float, ?_ease:Null<flixel.tweens.EaseFunction>, ?_onComplete:Null<TweenCallback> = null):Void{
		if(_onComplete == null){ _onComplete = function(tween:FlxTween){}; }
		if(_ease == null){ _ease = FlxEase.linear; }

		_time /= songPlaybackSpeed;

		scrollSpeedMultiplierOpponentTween.cancel();
		if(_time > 0){
			scrollSpeedMultiplierOpponentTween = tweenManager.tween(this, {scrollSpeedMultiplierOpponent: _value}, _time, {ease: _ease, onComplete: _onComplete});
		}
		else{
			scrollSpeedMultiplierOpponent = _value;
		}
	}

	public function setScrollSpeedMultiplierPlayer(_value:Float, _time:Float, ?_ease:Null<flixel.tweens.EaseFunction>, ?_onComplete:Null<TweenCallback> = null):Void{
		if(_onComplete == null){ _onComplete = function(tween:FlxTween){}; }
		if(_ease == null){ _ease = FlxEase.linear; }

		_time /= songPlaybackSpeed;

		scrollSpeedMultiplierPlayerTween.cancel();
		if(_time > 0){
			scrollSpeedMultiplierPlayerTween = tweenManager.tween(this, {scrollSpeedMultiplierPlayer: _value}, _time, {ease: _ease, onComplete: _onComplete});
		}
		else{
			scrollSpeedMultiplierPlayer = _value;
		}
	}

	public dynamic function updateScoreText():Void{
		scoreTxt.text = "Score:" + songStats.score;

		if(Config.showMisses == 1){
			scoreTxt.text += " | Misses:" + songStats.missCount;
		}
		else if(Config.showMisses == 2){
			scoreTxt.text += " | Combo Breaks:" + songStats.comboBreakCount;
		}

		if(Config.showAccuracy){
			scoreTxt.text += " | Accuracy:" + Utils.truncateFloat(songStats.accuracy, 2) + "%";
		}

		scoreTxt.screenCenter(X);
	}

	public dynamic function ratingPopup(rating:String):Void{
		comboUI.ratingPopup(rating);
	}

	public dynamic function comboPopup(number:Int):Void{
		comboUI.comboPopup(number);
	}

	public dynamic function breakPopup():Void{
		comboUI.breakPopup();
	}
	
	function comboBreak():Void{
		if(combo > minCombo){ breakPopup(); }

		if(combo > 0){ songStats.comboBreakCount++; }

		if(gf.dropAnims.length > 0){
			var dropAnimToPlay:Int = 0;
			for(v in gf.dropAnims){
				if(combo >= v){ dropAnimToPlay = v; }
			}
			gf.playAnim("drop" + dropAnimToPlay);
		}
		else{
			if(combo > minCombo){
				gf.danceLockout = gf.playAnim("sad");
			}
		}

		combo = 0;
	}

	function sortNotes():Void{
		notes.members = notes.members.filter(function(note:Note):Bool{ return note != null; });
		notes.sort(function(order:Int, obj1:Note, obj2:Note){
			return FlxSort.byValues(order, obj1.strumTime, obj2.strumTime);
		}, FlxSort.DESCENDING);
	}

	function sortSustains():Void{
		noteSustains.members = noteSustains.members.filter(function(noteSustain:NoteSustain):Bool{ return noteSustain != null; });
		noteSustains.sort(function(order:Int, obj1:NoteSustain, obj2:NoteSustain){
			return FlxSort.byValues(order, obj1.strumTime, obj2.strumTime);
		}, FlxSort.DESCENDING);
	}

	public function playSound(_embeddedSound:flixel.system.FlxAssets.FlxSoundAsset, _volume:Float = 1.0, _looped:Bool = false, ?_group:flixel.sound.FlxSoundGroup, _autoDestroy:Bool = true, ?_onComplete:Null<() -> Void>):FlxSound{
		var sound = FlxG.sound.play(_embeddedSound, _volume, _looped, _group, _autoDestroy, _onComplete);
		managedSounds.push(sound);
		return sound;
	}
	
	public function waitTimer(time:Float, onComplete:()->Void):FlxTimer{
		var timer = new FlxTimer(timerManager);
		timer.start(time, (_)->onComplete());
		return timer;
	}

	public function loopTimer(time:Float, onComplete:(loop:Int)->Void, loops:Int):FlxTimer{
		var timer = new FlxTimer(timerManager);
		timer.start(time, (t)->onComplete(t.elapsedLoops), loops);
		return timer;
	}

	function songPreload():Void {
		FlxG.sound.cache(Paths.inst(instSong != null ? instSong : chart.meta.song));
		
		if(Utils.exists(Paths.voices(chart.meta.song, "Player"))){
			FlxG.sound.cache(Paths.voices(chart.meta.song, "Player"));
			FlxG.sound.cache(Paths.voices(chart.meta.song, "Opponent"));
			vocalType = splitVocalTrack;
		}
		else if(Utils.exists(Paths.voices(chart.meta.song))){
			FlxG.sound.cache(Paths.voices(chart.meta.song));
		}
		else{
			vocalType = noVocalTrack;
		}

		var pauseSongName = "pause/breakfast";
		if(metadata != null){ pauseSongName = metadata.pauseMusic; }
		FlxG.sound.cache(Paths.music(pauseSongName));
	}

	override function switchState(_state:FlxState, ?_allowScriptedStates:Bool = true):Void{
		stopMusic();
		FlxG.signals.postStateSwitch.addOnce(function(){
			if(Utils.exists(Paths.voices(chart.meta.song, "Player"))){
				Assets.cache.removeSound(Paths.voices(chart.meta.song, "Player"));
				Assets.cache.removeSound(Paths.voices(chart.meta.song, "Opponent"));
			}
			else if(Utils.exists(Paths.voices(chart.meta.song))){
				Assets.cache.removeSound(Paths.voices(chart.meta.song));
			}
	
			if(instSong != null){
				Assets.cache.removeSound(Paths.inst(instSong));
			}
			else{
				Assets.cache.removeSound(Paths.inst(chart.meta.song));
			}
	
			var pauseSongName = "pause/breakfast";
			if(metadata != null){ pauseSongName = metadata.pauseMusic; }
			Assets.cache.removeSound(Paths.music(pauseSongName));
		});
		super.switchState(_state);
	}

	function preStateChange():Void{
		for(script in scripts){ script.exit(); }
		Conductor.resetBPMChanges();
		if(!keepFromChartEditor){
			fromChartEditor = false;
		}
	}

	override function onFocusLost(){
		if(!paused && Config.tabOutPause && !inCutscene){
			paused = true;
			openPauseScreen(true);
		}
		super.onFocusLost();
	}

	override function onFocus(){
		Utils.gc();
		super.onFocus();
	}
	
	private function set_scrollSpeedMultiplierPlayer(value:Float):Float{
		scrollSpeedMultiplierPlayer = value;

		final scrollSpeed = (Config.scrollSpeedOverride > 0 ? Config.scrollSpeedOverride : FlxMath.roundDecimal(chart.meta.scroll, 2)) * (scrollSpeedMultiplierPlayer);
		
		noteSustains.forEachAlive(function(sustain){
			if(sustain.mustPress){
				sustain.setSustainLength(scrollSpeed);
			}
		});

		return value;
	}

	private function set_scrollSpeedMultiplierOpponent(value:Float):Float{
		scrollSpeedMultiplierOpponent = value;

		final scrollSpeed = (Config.scrollSpeedOverride > 0 ? Config.scrollSpeedOverride : FlxMath.roundDecimal(chart.meta.scroll, 2)) * (scrollSpeedMultiplierOpponent);

		noteSustains.forEachAlive(function(sustain){
			if(!sustain.mustPress){
				sustain.setSustainLength(scrollSpeed);
			}
		});

		return value;
	}

	public static function setupSong(_song:String, _difficuly:Int, _storyMode:Bool = false, ?_returnLocation:String = null, ?_overrideInstrumental:String = null):Void{
		PlayState.chart = Chart.chartFromSong(_song, ["easy", "normal", "hard"][_difficuly]);
		PlayState.events = Chart.eventsFromSong(_song);
		PlayState.storyDifficulty = _difficuly;
		PlayState.isStoryMode = _storyMode;
		if(_returnLocation != null) 		{ PlayState.returnLocation = _returnLocation; }
		if(_overrideInstrumental != null)	{ PlayState.overrideInsturmental = _overrideInstrumental; }
	}

	public static function setSong(_chart:ChartFormat, _events:EventFormat):Void{
		PlayState.chart = _chart;
		PlayState.events = _events;
	}

	inline public static function isInPlayState():Bool{
		return Type.getClass(FlxG.state) == PlayState;
	}

	function executeEventsAtStart():Void{
		var removeFromEvents:Array<EventDefinition> = [];
		for(event in eventList){
			if(event.time > 0){ break; }
			if(event.time == 0 && Events.executeAtStart.contains(event.tag.split(";")[0])){
				executeEvent(event.tag);
				removeFromEvents.push(event);
			}
		}
		for(event in removeFromEvents){
			eventList.remove(event);
		}
	}

	public function adjustHealthWithModifier(amount:Float):Void{
		health += amount * (amount > 0 ? Config.healthMultiplier : Config.healthDrainMultiplier);
	}


	function set_paused(value:Bool):Bool{
		paused = value;
		camGame.fxActive = !paused;
		camOverlay.fxActive = !paused;
		camHUD.fxActive = !paused;
		return paused;
	}
}

enum abstract VocalType(Int) {
	var noVocalTrack = 0;
	var combinedVocalTrack = 1;
	var splitVocalTrack = 2;
}

typedef ScoreStats = {
	score:Int,
	highestCombo:Int,
	accuracy:Float,
	sickCount:Int,
	goodCount:Int,
	badCount:Int,
	shitCount:Int,
	susCount:Int,
	missCount:Int,
	comboBreakCount:Int,
}