package moe.star39.whatsapp_stickers_exporter

import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import androidx.annotation.NonNull
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry

/** WhatsappStickersExporterPlugin */
class WhatsappStickersExporterPlugin: FlutterPlugin, MethodCallHandler, ActivityAware, PluginRegistry.ActivityResultListener {
  /// The MethodChannel that will the communication between Flutter and native Android
  ///
  /// This local reference serves to register the plugin with the Flutter Engine and unregister it
  /// when the Flutter Engine is detached from the Activity
  private lateinit var channel: MethodChannel
  private var context: Context? = null

  private var activity: Activity? = null
  /// Waiting for the person to answer in WhatsApp.
  private var adding: Result? = null

  /// The packs before the one being added, put back when it isn't taken.
  private var configBefore: String? = null

  private var add_pack: Int = 200

  override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    channel = MethodChannel(flutterPluginBinding.binaryMessenger, "whatsapp_stickers_exporter")
    channel.setMethodCallHandler(this)
  }

  override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
    when (call.method) {
      "isStickerPackInstalled" -> {
        val stickerPackIdentifier = call.argument<String>("identifier");
        if (stickerPackIdentifier != null && context != null) {
          val installed = WhitelistCheck.isWhitelisted(context!!, stickerPackIdentifier)
          result.success(installed)
        }
      }
      "filesInUse" -> result.success(context?.let { ConfigFileManager.filesInUse(it) } ?: listOf<String>())
      "launchWhatsApp" -> {
        try {
          val launchIntent: Intent = context?.packageManager?.getLaunchIntentForPackage(WhitelistCheck.CONSUMER_WHATSAPP_PACKAGE_NAME)!!
          activity?.startActivity(launchIntent)
          result.success(true)
        } catch (e: Exception) {
          e.message?.let { Log.e("TEST", it) }
        }
      }
      "addStickerPack" -> {
        val context = context
        val activity = activity
        if (context == null || activity == null || adding != null) {
          result.error(InvalidPackException.OTHER, "busy", null)
          return
        }
        configBefore = ConfigFileManager.readConfigFile(context)
        try {
          val stickerPack: StickerPack = ConfigFileManager.fromMethodCall(context, call)
          StickerPackValidator.verifyStickerPackValidity(context, stickerPack)
          val packageManager = context.packageManager
          if (!WhitelistCheck.isWhatsAppConsumerAppInstalled(packageManager) &&
              !WhitelistCheck.isWhatsAppSmbAppInstalled(packageManager)) {
            throw InvalidPackException(InvalidPackException.OTHER, "WhatsApp is not installed on target device!")
          }
          // WhatsApp reads the pack from here while it asks the person.
          ConfigFileManager.addNewPack(context, stickerPack)
          val intent = createIntentToAddStickerPack(
              getContentProviderAuthority(context), stickerPack.identifier, stickerPack.name)
          adding = result
          activity.startActivityForResult(Intent.createChooser(intent, stickerPack.name), add_pack)
        } catch (e: Exception) {
          Log.e("WhatsappStickers", "Pack not added", e)
          adding = null
          restoreConfig()
          result.error((e as? InvalidPackException)?.code ?: InvalidPackException.FAILED, e.message, null)
        }
      }
      else -> {
        result.notImplemented()
      }
    }
  }

  override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
  }

  override fun onAttachedToActivity(binding: ActivityPluginBinding) {
    activity = binding.activity
    context = binding.activity.applicationContext;
    binding.addActivityResultListener(this)
  }

  override fun onDetachedFromActivityForConfigChanges() {
    activity = null
  }

  override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
    activity = binding.activity
    binding.addActivityResultListener(this)
  }

  override fun onDetachedFromActivity() {
    activity = null
    context = null
    adding = null
    configBefore = null
  }

  private fun restoreConfig() {
    val before = configBefore ?: return
    configBefore = null
    context?.let { ConfigFileManager.writeConfigFile(it, before) }
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
    if (requestCode != add_pack) return false
    val result = adding ?: return true
    adding = null
    if (resultCode == Activity.RESULT_CANCELED) {
      restoreConfig()
      val problem = data?.getStringExtra("validation_error")
      if (problem != null) {
        Log.e("WhatsappStickers", "WhatsApp refused the pack: $problem")
        result.error("error", problem, null)
      } else {
        result.error("cancelled", "cancelled", null)
      }
      return true
    }
    configBefore = null
    if (data?.hasExtra("already_added") == true) {
      result.error("already_added", "already_added", null)
    } else {
      result.success(null)
    }
    return true
  }

  fun createIntentToAddStickerPack(authority: String?, identifier: String?, stickerPackName: String?): Intent? {
    val intent = Intent()
    intent.action = "com.whatsapp.intent.action.ENABLE_STICKER_PACK"
    intent.putExtra(EXTRA_STICKER_PACK_ID, identifier)
    intent.putExtra(EXTRA_STICKER_PACK_AUTHORITY, authority)
    intent.putExtra(EXTRA_STICKER_PACK_NAME, stickerPackName)
    return intent
  }

  /// Get content provider Uri & String
  /// Accessible from class whitelist check
  companion object {

    private const val EXTRA_STICKER_PACK_ID = "sticker_pack_id"
    private const val EXTRA_STICKER_PACK_AUTHORITY = "sticker_pack_authority"
    private const val EXTRA_STICKER_PACK_NAME = "sticker_pack_name"

    @JvmStatic
    fun getContentProviderAuthorityURI(context: Context): Uri {
      return Uri.Builder().scheme(ContentResolver.SCHEME_CONTENT).authority(Companion.getContentProviderAuthority(context))
              .appendPath(StickerContentProvider.METADATA).build()
    }

    @JvmStatic
    fun getContentProviderAuthority(context: Context): String {
      return context.packageName + ".stickercontentprovider"
    }
  }
}
