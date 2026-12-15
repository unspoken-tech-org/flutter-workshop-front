package com.eletroluk.workshop

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Build
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Lado Android de `ChannelAndroidUpdatePlatform` (lib/services/update). */
class AppUpdateChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "com.eletroluk.workshop/app_update").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "canInstallPackages" -> result.success(canInstallPackages())
            "keepScreenOn" -> {
                keepScreenOn(call.arguments == true)
                result.success(null)
            }
            "openInstaller" -> openInstaller(call.argument<String>("path"), result)
            else -> result.notImplemented()
        }
    }

    // Antes da API 26 não há permissão por app: o próprio instalador trata a
    // opção global "fontes desconhecidas".
    private fun canInstallPackages(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            activity.packageManager.canRequestPackageInstalls()

    private fun keepScreenOn(enabled: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (enabled) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
    }

    private fun openInstaller(path: String?, result: MethodChannel.Result) {
        if (path == null) {
            result.error("invalid_path", null, null)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                activity,
                "${activity.packageName}.update_provider",
                File(path),
            )
            activity.startActivity(
                Intent(Intent.ACTION_VIEW)
                    .setDataAndType(uri, "application/vnd.android.package-archive")
                    // Tarefa própria, para o instalador sobreviver ao fim deste
                    // processo; CLEAR_TASK descarta o de uma tentativa anterior.
                    .addFlags(
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TASK,
                    ),
            )
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            result.error("no_installer", null, null)
        } catch (e: IllegalArgumentException) {
            result.error("invalid_path", null, null)
        } catch (e: SecurityException) {
            result.error("not_allowed", null, null)
        }
    }
}
