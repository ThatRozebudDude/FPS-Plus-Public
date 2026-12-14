package extensions.flixel;

import flixel.util.FlxSpriteUtil;
import openfl.display.Graphics;
import flixel.util.FlxColor;
import flixel.util.FlxColorTransformUtil;
import flixel.graphics.tile.FlxDrawTrianglesItem;
import flixel.math.FlxPoint;
import flixel.graphics.tile.FlxDrawTrianglesItem.DrawData;
import animate.internal.RenderTexture;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;
import flixel.math.FlxMatrix;
import flixel.math.FlxRect;
import flixel.system.FlxAssets.FlxShader;
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.OpenGLRenderer;
import openfl.geom.ColorTransform;
import shaders.CustomBlendShader;

//Extension that uses shaders to support additional blend modes on devices that do not support Khronos extensions.
//Based on base game's FunkinCamera.

@:access(openfl.display.DisplayObject)
@:access(openfl.display.BitmapData)
@:access(openfl.display3D.Context3D)
@:access(openfl.display3D.textures.TextureBase)
@:access(flixel.graphics.FlxGraphic)
@:access(flixel.graphics.frames.FlxFrame)
@:access(openfl.display.OpenGLRenderer)
@:access(openfl.geom.ColorTransform)
class FlxCameraExt extends FlxCamera
{
	
	public static var hasKhronosExtension(get, never):Bool;
	static function get_hasKhronosExtension(){
		return OpenGLRenderer.__complexBlendsSupported ?? false;
	}

	static var renderer(get, default):OpenGLRenderer;
	static inline function get_renderer():OpenGLRenderer{
		if (renderer == null){
			renderer = new OpenGLRenderer(FlxG.stage.context3D);
			renderer.__worldTransform = new openfl.geom.Matrix();
			renderer.__worldColorTransform = new ColorTransform();
		}

		return renderer;
	}

	static final KHR_BLEND_MODES:Array<BlendMode> = [
		DARKEN,
		HARDLIGHT,
		OVERLAY,
		DIFFERENCE,
		COLORDODGE,
		COLORBURN,
		SOFTLIGHT,
		EXCLUSION,
		HUE,
		SATURATION,
		COLOR,
		LUMINOSITY
  	];

	var _blendShader:CustomBlendShader;
	var _backgroundFrame:FlxFrame;

	var _blendRenderTexture:RenderTexture;
	var _backgroundRenderTexture:RenderTexture;

	var _cameraTexture:BitmapData;
	var _cameraMatrix:FlxMatrix;

	var clampedScale:Float = Math.max(1, Lib.current.stage.window.scale);

	override public function new(x:Float = 0, y:Float = 0, width:Int = 0, height:Int = 0, zoom:Float = 0){
		super(x, y, width, height, zoom);
 			
		//Only set up blend shader stuff if Khronos extension isn't available.
		if(!hasKhronosExtension){
			_backgroundFrame = new FlxFrame(new FlxGraphic('', null));
			_backgroundFrame.frame = new FlxRect();

			_blendShader = new CustomBlendShader();

			clampedScale = Math.max(1, Lib.current.stage.window.scale);

			_backgroundRenderTexture = new RenderTexture(this.width, this.height);
			_blendRenderTexture = new RenderTexture(this.width, this.height);

			_cameraMatrix = new FlxMatrix();
			_cameraTexture = new BitmapData(Std.int(this.width * clampedScale), Std.int(this.height * clampedScale));
		}

		filters = [];
	}

	override function drawPixels(?frame:FlxFrame, ?pixels:BitmapData, matrix:FlxMatrix, ?transform:ColorTransform, ?blend:BlendMode, ?smoothing:Bool = false, ?shader:FlxShader):Void{
		if(KHR_BLEND_MODES.contains(blend) && !hasKhronosExtension){
			drawCameraScreen(_cameraTexture, this);

			_backgroundFrame.frame.set(0, 0, this.width, this.height);

			this.clearDrawStack();
			this.canvas.graphics.clear();

			_blendRenderTexture.init(this.width, this.height);
			_blendRenderTexture.drawToCamera((camera, frameMatrix) -> {
				var pivotX:Float = width / 2;
				var pivotY:Float = height / 2;

				frameMatrix.copyFrom(matrix);
				frameMatrix.translate(-pivotX, -pivotY);
				frameMatrix.scale(this.scaleX, this.scaleY);
				frameMatrix.translate(pivotX, pivotY);
				camera.drawPixels(frame, pixels, frameMatrix, transform, null, smoothing, shader);
			});
			_blendRenderTexture.render();

			_blendShader.sourceSwag = _blendRenderTexture.graphic.bitmap;
			_blendShader.backgroundSwag = _cameraTexture;

			_blendShader.blendSwag = blend;
			_blendShader.shader.updateViewInfo(width, height, this);

			_backgroundFrame.parent.bitmap = _blendRenderTexture.graphic.bitmap;

			_backgroundRenderTexture.init(Std.int(this.width * clampedScale), Std.int(this.height * clampedScale));
			_backgroundRenderTexture.drawToCamera((camera, matrix) -> {
				camera.zoom = this.zoom;
				matrix.scale(clampedScale, clampedScale);
				camera.drawPixels(_backgroundFrame, null, matrix, canvas.transform.colorTransform, null, false, _blendShader.shader);
			});

			_backgroundRenderTexture.render();

			//resize the frame so it always fills the screen
			_cameraMatrix.identity();
			_cameraMatrix.scale(1 / (this.scaleX * clampedScale), 1 / (this.scaleY * clampedScale));
			_cameraMatrix.translate(((width - width / this.scaleX) * 0.5), ((height - height / this.scaleY) * 0.5));

			super.drawPixels(_backgroundRenderTexture.graphic.imageFrame.frame, null, _cameraMatrix, null, null, smoothing, null);
		}
		else{
			super.drawPixels(frame, pixels, matrix, transform, blend, smoothing, shader);
		}
	}


	public static function drawCameraScreen(bitmap:BitmapData, camera:FlxCamera, clearBitmap:Bool = true, drawFlashSprite:Bool = false):BitmapData{
		var matrix:FlxMatrix = new FlxMatrix();
		var pivotX:Float = FlxG.scaleMode.scale.x;
		var pivotY:Float = FlxG.scaleMode.scale.y;

		matrix.setTo(1 / pivotX, 0, 0, 1 / pivotY, camera.flashSprite.x / pivotX, camera.flashSprite.y / pivotY);

		if(clearBitmap){
			bitmap.__fillRect(bitmap.rect, 0, true);
		}

		camera.render();
		camera.flashSprite.__update(false, true);

		renderer.__cleanup();

		renderer.setShader(renderer.__defaultShader);
		renderer.__allowSmoothing = false;
		renderer.__pixelRatio = Lib.current.stage.window.scale;
		renderer.__worldAlpha = 1 / camera.flashSprite.__worldAlpha;
		renderer.__worldTransform.copyFrom(camera.flashSprite.__renderTransform);
		renderer.__worldTransform.invert();
		renderer.__worldTransform.concat(matrix);
		renderer.__worldColorTransform.__copyFrom(camera.flashSprite.__worldColorTransform);
		renderer.__worldColorTransform.__invert();
		renderer.__setRenderTarget(bitmap);

		if(drawFlashSprite){
			bitmap.__drawGL(camera.flashSprite, renderer);
		}
		else{
			bitmap.__drawGL(camera.canvas, renderer);
		}

		return bitmap;
	}

	override function destroy():Void{
		super.destroy();

		if(!hasKhronosExtension){
			_blendRenderTexture.destroy();
			_backgroundRenderTexture.destroy();
			_cameraTexture.dispose();
		}
	}

	override function __get__rotated__matrix():FlxMatrix{
		__angleMatrix.identity();
		__angleMatrix.translate(-width * 0.5, -height * 0.5);
		if(shakeMatrixFix){
			__angleMatrix.translate(_fxShakeXOffset, _fxShakeYOffset);
		}
		__angleMatrix.scale(scaleX, scaleY);
		//__angleMatrix.scale(totalScaleX, totalScaleY);
		if(!(_sinScrollAngle == 0 && _cosScrollAngle == 1)){
			__angleMatrix.rotateWithTrig(_cosScrollAngle, _sinScrollAngle);
		}
		__angleMatrix.translate(width * 0.5, height * 0.5);
		//__angleMatrix.translate(x, y); //EVIL!
		__angleMatrix.scale(FlxG.scaleMode.scale.x, FlxG.scaleMode.scale.y);
		return __angleMatrix;
	}

	@:privateAccess
	override public function drawTriangles(graphic:FlxGraphic, vertices:DrawData<Float>, indices:DrawData<Int>, uvtData:DrawData<Float>, ?colors:DrawData<Int>, ?position:FlxPoint, ?blend:BlendMode, repeat:Bool = false, smoothing:Bool = false, ?transform:ColorTransform, ?shader:FlxShader):Void{
		if (FlxG.renderBlit){
			if (position == null){
				position = FlxCamera.renderPoint.set();
			}

			_bounds.copyFrom(__get__bounds()); 

			var verticesLength:Int = vertices.length;
			var currentVertexPosition:Int = 0;

			var tempX:Float, tempY:Float;
			var i:Int = 0;
			var bounds = FlxCamera.renderRect.set();
			FlxCamera.drawVertices.splice(0, FlxCamera.drawVertices.length);

			while (i < verticesLength){
				tempX = position.x + vertices[i];
				tempY = position.y + vertices[i + 1];

				FlxCamera.drawVertices[currentVertexPosition++] = tempX;
				FlxCamera.drawVertices[currentVertexPosition++] = tempY;

				if (i == 0){
					bounds.set(tempX, tempY, 0, 0);
				}
				else{
					FlxDrawTrianglesItem.inflateBounds(bounds, tempX, tempY);
				}

				i += 2;
			}

			position.putWeak();

			if (!_bounds.overlaps(bounds)){
				FlxCamera.drawVertices.splice(FlxCamera.drawVertices.length - verticesLength, verticesLength);
			}
			else{
				FlxCamera.trianglesSprite.graphics.clear();
				FlxCamera.trianglesSprite.graphics.beginBitmapFill(graphic.bitmap, null, repeat, smoothing);
				FlxCamera.trianglesSprite.graphics.drawTriangles(FlxCamera.drawVertices, indices, uvtData);
				FlxCamera.trianglesSprite.graphics.endFill();

				// TODO: check this block of code for cases, when zoom < 1 (or initial zoom?)...
				if (_useBlitMatrix){
					_helperMatrix.copyFrom(_blitMatrix);
				}
				else{
					_helperMatrix.identity();
					_helperMatrix.translate(-viewMarginLeft, -viewMarginTop);
				}

				buffer.draw(FlxCamera.trianglesSprite, _helperMatrix, transform);

				#if FLX_DEBUG
				if (FlxG.debugger.drawDebug){
					var gfx:Graphics = FlxSpriteUtil.flashGfx;
					gfx.clear();
					gfx.lineStyle(1, FlxColor.BLUE, 0.5);
					gfx.drawTriangles(FlxCamera.drawVertices, indices);
					buffer.draw(FlxSpriteUtil.flashGfxSprite, _helperMatrix);
				}
				#end
				// End of TODO...
			}

			bounds.put();
		}
		else{
			_bounds.copyFrom(__get__bounds());
			final isColored = (colors != null && colors.length != 0) || (transform != null && FlxColorTransformUtil.hasRGBMultipliers(transform));
			final hasColorOffsets = (transform != null && FlxColorTransformUtil.hasRGBAOffsets(transform));

			final drawItem = startTrianglesBatch(graphic, smoothing, isColored, blend, hasColorOffsets, shader);
			drawItem.addTriangles(vertices, indices, uvtData, colors, position, _bounds, transform);
		}
	}
	
}