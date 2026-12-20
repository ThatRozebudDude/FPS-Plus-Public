package modding;

import flixel.FlxG;
import haxe.Json;
import menus.config.CacheReload;
import openfl.Assets;
import polymod.Polymod;
import restricted.RestrictedUtils;
import transition.CustomTransition;
import transition.data.InstantTransition;
import utils.ClassMacro;

using StringTools;

class PolymodHandler
{

	public static final API_VERSION:Array<Int> = [1, 10, 0];
	public static final API_VERSION_STRING:String = API_VERSION[0]+"."+API_VERSION[1]+"."+API_VERSION[2];

	public static final ASSETS_FOLDER:String =
	#if (REDIRECT_ASSETS_FOLDER && macos)
	"../../../../../../../assets"
	#elseif REDIRECT_ASSETS_FOLDER
	"../../../../assets"
	#else
	"assets"
	#end;

	public static var MODS_FOLDER:String =
	#if (REDIRECT_ASSETS_FOLDER && macos)
	"../../../../../../../mods"
	#elseif REDIRECT_ASSETS_FOLDER
	"../../../../mods"
	#else
	"mods"
	#end;
	
	public static var allModDirs:Array<String>;
	public static var disabledModDirs:Array<String>;
	public static var malformedMods:Map<String, ModError>;
	
	public static var loadedModDirs:Array<String>;
	public static var loadedModMetadata:Array<ModMetadata>;

	static var uidToFolder:Map<String, String>;
	static var modMetadata:Map<String, Dynamic>;

	public static function init():Void{
		if(Main.launchArguments.no_mods){ MODS_FOLDER = ""; }
		buildImports();
		reInit();
		//scriptableClassCheck();
	}

	public static function reload(restartState:Bool = true):Void{
		reloadScripts();
		//scriptableClassCheck();
		if(restartState){ //Using CustomTransition since the transition is what handles the cache stuff. This is what FlxUIStateExt uses in it's switchState function.
			CustomTransition.transition(new InstantTransition(), Type.createInstance(Type.getClass(FlxG.state), []));
		}
	}

	public static function reInit():Void{
		buildModDirectories();

		loadedModMetadata = Polymod.init({
			modRoot: MODS_FOLDER,
			dirs: loadedModDirs,
			useScriptedClasses: false,
			loadScriptsAsync: false,
			errorCallback: onPolymodError,
			ignoredFiles: buildIgnoreList(),
			frameworkParams: {
				coreAssetRedirect: ASSETS_FOLDER
			}
		});

		//trace("Mod Meta List: " + loadedModMetadata);

		Polymod.clearCache();

		reloadScripts();

		Utils.clearCachedAssetList();
		CacheReload.buildPreloadList();
	}

	public static function buildModDirectories():Void{
		if(!Main.launchArguments.no_mods){
			RestrictedUtils.createDirectoryIfNonexistent(MODS_FOLDER);

			//Get disabled list. Create file if not already created.
			var disabled:String;
			if(sys.FileSystem.exists(MODS_FOLDER + "/disabled")){
				disabled = sys.io.File.getContent(MODS_FOLDER + "/disabled");
			}
			else{
				disabled = "";
				sys.io.File.saveContent(MODS_FOLDER + "/disabled", "");
				trace("\"disable\" not found, creating");
			}

			disabledModDirs = disabled.split("\n");
			for(dir in disabledModDirs){ dir = dir.trim(); }
			while(disabledModDirs.contains("")){
				disabledModDirs.remove("");
			}

			//trace("Disabled Mod List: " + disabledModDirs);
			
			//Get all directories in the mods folder.
			allModDirs = sys.FileSystem.readDirectory(MODS_FOLDER + "/");
			if(allModDirs == null){ allModDirs = []; }

			//trace("Mod Directories: " + allModDirs);

			//Remove all non-folder entries.
			allModDirs = allModDirs.filter(function(path){ return sys.FileSystem.isDirectory(MODS_FOLDER + "/" + path); });

			//trace("Culled Mod Directories: " + allModDirs);

			var order:String;
			if(sys.FileSystem.exists(MODS_FOLDER + "/order")){
				order = sys.io.File.getContent(MODS_FOLDER + "/order");
			}
			else{
				order = "";
				sys.io.File.saveContent(MODS_FOLDER + "/order", "");
				trace("\"order\" not found, creating");
			}

			var modOrder = order.split("\n");
			var modOrderFilter:Array<String> = [];
			var dupelicateList:Array<String> = [];
			for(dir in modOrder){
				dir = dir.trim();
				if(!allModDirs.contains(dir) || dupelicateList.contains(dir)){
					modOrderFilter.push(dir);
					continue;
				}
				dupelicateList.push(dir);
			}

			modOrder = modOrder.filter(function(dir){
				var r = true;
				if(modOrderFilter.contains(dir)){
					r = false;
					modOrderFilter.remove(dir);
				}
				return r;
			});

			for(dir in allModDirs){
				if(!modOrder.contains(dir)){
					modOrder.unshift(dir);
				}
			}

			allModDirs = modOrder;
			while(allModDirs.contains("")){
				allModDirs.remove("");
			}

			var write:String = "";
			for(dir in allModDirs){ write += dir+"\n"; }
			sys.io.File.saveContent(MODS_FOLDER + "/order", write);

			loadedModDirs = [];

			//Remove disabled mods from this list.
			for(path in allModDirs){
				if(!disabledModDirs.contains(path)){
					loadedModDirs.push(path);
				}
			}

			//trace("Checking Mod Directories: " + loadedModDirs);

			//Do version handling
			//For some reason, the version rule didnt't actually seem to be preventing mods from loading(?) so I'll manually check to cull the mods from the list.
			malformedMods = new Map<String, ModError>();
			uidToFolder = new Map<String, String>();
			modMetadata = new Map<String, Dynamic>();

			for(mod in loadedModDirs){
				if(!sys.FileSystem.exists(MODS_FOLDER + "/" + mod + "/meta.json")){
					malformedMods.set(mod, MISSING_META_JSON);
					trace("COULD NOT LOAD MOD \"" + mod + "\": MISSING_META_JSON");
					continue;
				}

				var json = Json.parse(sys.io.File.getContent(MODS_FOLDER + "/" + mod + "/meta.json"));
				if(json.api_version == null || json.mod_version == null){
					malformedMods.set(mod, MISSING_VERSION_FIELDS);
					trace("COULD NOT LOAD MOD \"" + mod + "\": MISSING_VERSION_FIELDS");
					continue;
				}

				var modAPIVersion:Array<Int> = getSeparatedVersionNumber(json.api_version);
				if(json.uid == null && modAPIVersion[1] >= 4){
					malformedMods.set(mod, MISSING_UID);
					trace("COULD NOT LOAD MOD \"" + mod + "\": MISSING_UID");
					continue;
				}

				if(modAPIVersion[0] < API_VERSION[0]){
					malformedMods.set(mod, API_VERSION_TOO_OLD);
					trace("COULD NOT LOAD MOD \"" + mod + "\": API_VERSION_TOO_OLD");
					continue;
				}
				else if(modAPIVersion[0] > API_VERSION[0]){
					malformedMods.set(mod, API_VERSION_TOO_NEW);
					trace("COULD NOT LOAD MOD \"" + mod + "\": API_VERSION_TOO_NEW");
					continue;
				}

				if(modAPIVersion[1] > API_VERSION[1]){
					malformedMods.set(mod, API_VERSION_TOO_NEW);
					trace("COULD NOT LOAD MOD \"" + mod + "\": API_VERSION_TOO_NEW");
					continue;
				}

				if(json.uid != null){
					uidToFolder.set(json.uid, mod);
				}
				modMetadata.set(mod, json);
			}

			loadedModDirs = loadedModDirs.filter(function(mod){ return !malformedMods.exists(mod); });
		}
		else{
			allModDirs = [];
			disabledModDirs = [];
			malformedMods = new Map<String, ModError>();
			loadedModDirs = [];
			loadedModMetadata = [];
		}
	}

	static function reloadScripts():Void{
		loadScripts(false).result();
		note.NoteType.initTypes();
		events.Events.initEvents();
	}

	public static function loadScripts(async:Bool = true):lime.app.Future<{success:Int, total:Int}>{
		Polymod.clearScripts();

		if(async){
			return Polymod.registerAllScriptClassesAsync().then((result) -> {
				var total:Int = 0;
				var success:Int = 0;
	
				for(future in result){
					total += 1;
					success += future.isComplete ? 1 : 0;
				}
	
				return lime.app.Future.withValue({
					success: success,
					total: total
				});
			});
		}
		else{
			var result = Polymod.registerAllScriptClasses();

			var total:Int = 0;
			var success:Int = 0;

			for(v in result){
				total += 1;
				success += v ? 1 : 0;
			}
	
			return lime.app.Future.withValue({
				success: success,
				total: total
			});
		}
	}

	/*static function scriptableClassCheck():Void{
		trace("<== CLASSES ==>");
		trace("ScriptableCharacter: " + characters.ScriptableCharacter.listScriptClasses());
		trace("ScriptableEvents: " + events.ScriptableEvents.listScriptClasses());
		trace("ScriptableNoteTypes: " + note.ScriptableNoteType.listScriptClasses());
		trace("ScriptableNoteSkin: " + note.ScriptableNoteSkin.listScriptClasses());
		trace("ScriptableCutscene: " + cutscenes.ScriptableCutscene.listScriptClasses());
		trace("ScriptableStage: " + stages.ScriptableStage.listScriptClasses());
		trace("ScriptableScript: " + scripts.ScriptableScript.listScriptClasses());
		trace("ScriptableCharacterSelectCharacter: " + characterSelect.ScriptableCharacterSelectCharacter.listScriptClasses());
		trace("ScriptableDJCharacter: " + freeplay.ScriptableDJCharacter.listScriptClasses());
		trace("ScriptableResultsCharacter: " + results.ScriptableResultsCharacter.listScriptClasses());

		trace("<== CUSTOM OBJECTS ==>");
		trace("ScriptableObject: " + objects.ScriptableObject.listScriptClasses());
		trace("ScriptableSprite: " + objects.ScriptableSprite.listScriptClasses());
		trace("ScriptableAtlasSprite: " + objects.ScriptableAtlasSprite.listScriptClasses());
		trace("ScriptableSpriteGroup: " + objects.ScriptableSpriteGroup.listScriptClasses());
	}*/

	static function onPolymodError(error:PolymodError):Void{
		//Perform an action based on the error code.
		switch(error.code){ //Future for polymod stuff.
			case MOD_MISSING_ICON:
				
			default:
				//Log the message based on its severity.
				switch (error.severity){
					case INFO | DEBUG:
						//does nothing lol
					case WARNING | ERROR:
						trace(error.message, null);
				}
		}
	}

	static function buildImports():Void{

		//Default imports
		Polymod.addDefaultImport(Alphabet);
		Polymod.addDefaultImport(Assets);
		Polymod.addDefaultImport(Character);
		Polymod.addDefaultImport(Conductor);
		Polymod.addDefaultImport(Highscore);
		#if BACKWARD_COMPATIBILITY Polymod.addDefaultImport(menus.mainMenu.MainMenuState); #end
		Polymod.addDefaultImport(Paths);
		Polymod.addDefaultImport(Scoring);
		#if BACKWARD_COMPATIBILITY Polymod.addDefaultImport(Song); #end
		Polymod.addDefaultImport(Chart);
		Polymod.addDefaultImport(Tags);
		Polymod.addDefaultImport(Utils);
		//#if BACKWARD_COMPATIBILITY Polymod.addDefaultImport(graphics.VideoHandler); #end

		Polymod.addDefaultImport(MusicBeatState);
		Polymod.addDefaultImport(MusicBeatSubState);
		
		Polymod.addDefaultImport(PlayState);
		
		Polymod.addDefaultImport(PauseSubState);
		Polymod.addDefaultImport(PauseSubState.BasePauseSubState);

		Polymod.addDefaultImport(GameOverSubState);
		Polymod.addDefaultImport(GameOverSubState.BaseGameOverSubState);

		Polymod.addDefaultImport(graphics.AtlasSprite);

		Polymod.addDefaultImport(note.Note);
		Polymod.addDefaultImport(note.NoteSustain);
		
		Polymod.addDefaultImport(shaders.RuntimeShader);
		
		Polymod.addDefaultImport(modding.ScriptingUtil);
		Polymod.addDefaultImport(modding.ReflectUtil);
		Polymod.addDefaultImport(modding.ScriptingUtil.BlendMode);
		Polymod.addDefaultImport(modding.ScriptingUtil.FlxTextBorderStyle);
		Polymod.addDefaultImport(modding.ScriptingUtil.FlxTweenType);
		Polymod.addDefaultImport(modding.ScriptingUtil.FlxAxes);
		Polymod.addDefaultImport(modding.ScriptingUtil.ScriptRank, "Rank");
		
		Polymod.addDefaultImport(modding.ScriptingUtil.ScriptBinds, "Binds");
		Polymod.addDefaultImport(modding.ScriptingUtil.ScriptConfig, "Config");
		Polymod.addDefaultImport(modding.ScriptingUtil.ScriptCacheConfig, "CacheConfig");
		Polymod.addDefaultImport(modding.ScriptingUtil.ScriptModConfig, "ModConfig");

		//Import scriptable classes so they can be made without importing
		Polymod.addDefaultImport(characters.CharacterInfoBase);
		Polymod.addDefaultImport(note.NoteType);
		Polymod.addDefaultImport(events.Events);
		Polymod.addDefaultImport(stages.BaseStage);

		Polymod.addDefaultImport(cutscenes.ScriptedCutscene);
		Polymod.addDefaultImport(scripts.Script);
		Polymod.addDefaultImport(menus.freeplay.DJCharacter);
		Polymod.addDefaultImport(menus.characterSelect.CharacterSelectCharacter);
		Polymod.addDefaultImport(note.NoteSkinBase);
		Polymod.addDefaultImport(menus.results.ResultsCharacter);

		Polymod.addDefaultImport(objects.ScriptableObject.ScriptedObject);
		Polymod.addDefaultImport(objects.ScriptableSprite.ScriptedSprite);
		Polymod.addDefaultImport(objects.ScriptableAtlasSprite.ScriptedAtlasSprite);
		Polymod.addDefaultImport(objects.ScriptableSpriteGroup.ScriptedSpriteGroup);
		Polymod.addDefaultImport(objects.ScriptableOpenFLSprite.ScriptedOpenFLSprite);

		Polymod.addDefaultImport(scripts.ScriptedState);
		Polymod.addDefaultImport(MusicBeatSubState);
		
		Polymod.addDefaultImport(flixel.FlxSprite);
		Polymod.addDefaultImport(openfl.display.Sprite);
		Polymod.addDefaultImport(flixel.system.FlxAssets.FlxShader);

		Polymod.addDefaultImport(transition.BaseTransition);
		
		//Alias
		Polymod.addImportAlias("Binds", modding.ScriptingUtil.ScriptBinds);
		Polymod.addImportAlias("config.Config", modding.ScriptingUtil.ScriptConfig);
		Polymod.addImportAlias("config.CacheConfig", modding.ScriptingUtil.ScriptCacheConfig);
		Polymod.addImportAlias("modding.ModConfig", modding.ScriptingUtil.ScriptModConfig);
		
		Polymod.addImportAlias("lime.utils.Assets", Assets);
		Polymod.addImportAlias("openfl.utils.Assets", Assets);
		Polymod.addImportAlias("haxe.Json", modding.ScriptingUtil.NativeJson);
		
		Polymod.addImportAlias("flash.display.BlendMode", modding.ScriptingUtil.BlendMode);
		Polymod.addImportAlias("openfl.display.BlendMode", modding.ScriptingUtil.BlendMode);
		Polymod.addImportAlias("flixel.util.FlxAxes", modding.ScriptingUtil.FlxAxes);
		
		Polymod.addImportAlias("flixel.math.FlxPoint", flixel.math.FlxPoint.FlxBasePoint);

		Polymod.addImportAlias("flixel.text.FlxText", extensions.flixel.FlxTextExt);
		Polymod.addImportAlias("flixel.FlxCamera", extensions.flixel.FlxCameraExt);

		Polymod.addImportAlias("debug.ChartingState", editors.chart.ChartingState);
		Polymod.addImportAlias("debug.AnimationDebug", editors.AnimationEditor);

		// `Sys`
		// Sys.command() can run malicious processes
		Polymod.blacklistImport("Sys");

		// `Reflect`
		// Reflect.callMethod() can access blacklisted packages
		Polymod.blacklistImport("Reflect");

		// `Type`
		// Type.createInstance(Type.resolveClass()) can access blacklisted packages
		Polymod.blacklistImport("Type");

		// `cpp.Lib`
		// Lib.load() can load malicious DLLs
		Polymod.blacklistImport("cpp.Lib");

		// `Unserializer`
		// Unserializer.DEFAULT_RESOLVER.resolveClass() can access blacklisted packages
		Polymod.blacklistImport("haxe.Unserializer");

		// `lime.system.CFFI`
		// Can load and execute compiled binaries.
		Polymod.blacklistImport("lime.system.CFFI");

		// `lime.system.JNI`
		// Can load and execute compiled binaries.
		Polymod.blacklistImport("lime.system.JNI");

		// `lime.system.System`
		// System.load() can load malicious DLLs
		Polymod.blacklistImport("lime.system.System");

		// `lime.utils.Assets`
		// Literally just has a private `resolveClass` function for some reason?
		Polymod.blacklistImport("lime.utils.Assets");
		Polymod.blacklistImport("openfl.utils.Assets");
		Polymod.blacklistImport("openfl.Lib");
		Polymod.blacklistImport("openfl.system.ApplicationDomain");
		Polymod.blacklistImport("openfl.net.SharedObject");

		Polymod.blacklistImport("lime.utils.AssetLibrary");

		Polymod.blacklistImport("lime.system.System");

		Polymod.blacklistImport("openfl.desktop.NativeProcess");

		// `openfl.desktop.NativeProcess`
		// Can load native processes on the host operating system.
		Polymod.blacklistImport("openfl.desktop.NativeProcess");

		//Restricted stuff from FPS Plus
		Polymod.blacklistImport("restricted.RestrictedUtils");

		// `flixel.util.FlxSave`
		// resolveFlixelClasses() can access blacklisted packages
		Polymod.blacklistStaticFields(flixel.util.FlxSave, ["resolveFlixelClasses"]);

		// Disallow direct manipulation of save data.
		Polymod.blacklistStaticFields(flixel.FlxG, ["save"]);

		// `haxe.Unserializer`
		// Just to be double-sure, lets blacklist some fields of the Unserializer to make it harder to use if you DO get one.
		Polymod.blacklistStaticFields(haxe.Unserializer, ["run"]);
		Polymod.blacklistInstanceFields(haxe.Unserializer, ["unserialize"]);

		Polymod.blacklistInstanceFields(openfl.net.Socket, ["readObject"]);
		Polymod.blacklistInstanceFields(openfl.utils.ByteArray.ByteArrayData, ["readObject"]);

		// `polymod.*`
		// Contains functions which may allow for un-blacklisting other modules.
		for(cls in ClassMacro.listClassesInPackage("polymod")){
			if (cls == null) continue;
			var className:String = Type.getClassName(cls);
			Polymod.blacklistImport(className);
		}

		// `hscript.*
		// Contains functions which may allow for interpreting unsanitized strings.
		for(cls in ClassMacro.listClassesInPackage("hscript")){
			if (cls == null) continue;
			var className:String = Type.getClassName(cls);
			Polymod.blacklistImport(className);
		}

		// `sys.*`
		// Access to system utilities such as the file system.
		for(cls in ClassMacro.listClassesInPackage("sys")){
			if (cls == null) continue;
			var className:String = Type.getClassName(cls);
			Polymod.blacklistImport(className);
		}
	}

	static function buildIgnoreList():Array<String>{
		var result = Polymod.getDefaultIgnoreList();

		result.push(".vscode");
		result.push(".git");
		result.push(".gitignore");
		result.push(".gitattributes");
		result.push("README.md");

		return result;
	}

	//Use a mod's UID to look up what folder it's in. Useful to make sure you have the right folder in case the user renamed it.
	public static function getModFolderFromUid(uid:String):String{
		if(uidToFolder.exists(uid)){
			return uidToFolder.get(uid);
		}
		return null;
	}

	public static function getModMetaFromUid(uid:String):Dynamic{
		if(uidToFolder.exists(uid)){
			return getModMetaFromFolder(uidToFolder.get(uid));
		}
		return null;
	}

	public static function getModMetaFromFolder(folder:String):Dynamic{
		if(modMetadata.exists(folder)){
			return modMetadata.get(folder);
		}
		return null;
	}

	inline public static function getSeparatedVersionNumber(version:String):Array<Int>{
		return [Std.parseInt(version.split(".")[0]), Std.parseInt(version.split(".")[1]), Std.parseInt(version.split(".")[2])];
	}

	//Checks through the loaded mods to see what mod a file is from. Returns `null` if it's not a mod file.
	public static function getAssetModFolder(path:String):String{
		for(mod in loadedModDirs){
			if(sys.FileSystem.exists(MODS_FOLDER + '/$mod/' + path.split("assets/")[1])){
				return mod;
			}
		}
		return null;
	}
}

enum ModError{
	MISSING_META_JSON;
	MISSING_VERSION_FIELDS;
	MISSING_UID;
	API_VERSION_TOO_OLD;
	API_VERSION_TOO_NEW;
}