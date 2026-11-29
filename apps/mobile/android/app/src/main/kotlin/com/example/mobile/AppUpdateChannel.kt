package com.example.mobile

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.security.MessageDigest

class UpdateApkProvider : FileProvider()

internal class AppUpdateChannel(private val activity: Activity) {
    private val updateDirectory = File(activity.cacheDir, "app-updates")

    fun register(messenger: BinaryMessenger) {
        MethodChannel(
            messenger,
            "lingoroad/app_update",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getInfo" -> result.success(
                        mapOf(
                            "version" to installedPackage().versionName,
                            "abis" to Build.SUPPORTED_ABIS.toList(),
                            "cacheDirectory" to updateDirectory.absolutePath,
                        ),
                    )
                    "install" -> prepareInstall(call, result)
                    else -> result.notImplemented()
                }
            } catch (_: InvalidUpdate) {
                result.error("invalid_update", "APK không khớp với phiên bản hoặc chữ ký của LingoRoad.", null)
            } catch (_: Exception) {
                result.error("update_unavailable", "Chưa mở được trình cài đặt. Hãy thử lại.", null)
            }
        }
    }

    private fun prepareInstall(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path") ?: throw InvalidUpdate()
        val file = File(path).canonicalFile
        if (file.name != "update.apk" ||
            file.parentFile?.parentFile != updateDirectory.canonicalFile ||
            !file.isFile ||
            file.length() > 256L * 1024 * 1024
        ) {
            throw InvalidUpdate()
        }

        val expectedDigest = call.argument<String>("sha256")
        if (expectedDigest == null || !expectedDigest.matches(Regex("[a-f0-9]{64}")) ||
            sha256(file) != expectedDigest
        ) {
            throw InvalidUpdate()
        }

        val installed = installedPackage()
        val candidate = readArchive(file) ?: throw InvalidUpdate()
        val currentSigners = signers(installed)
        if (candidate.packageName != activity.packageName ||
            candidate.versionName != call.argument<String>("version") ||
            versionCode(candidate) <= versionCode(installed) ||
            currentSigners.isEmpty() ||
            signers(candidate) != currentSigners
        ) {
            throw InvalidUpdate()
        }

        activity.runOnUiThread {
            try {
                if (activity.isFinishing || activity.isDestroyed) {
                    result.error("update_unavailable", "Hãy mở lại LingoRoad để cài bản cập nhật.", null)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    !activity.packageManager.canRequestPackageInstalls()
                ) {
                    activity.startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.fromParts("package", activity.packageName, null),
                        ),
                    )
                    result.success(false)
                } else {
                    val apk = FileProvider.getUriForFile(
                        activity,
                        "${activity.packageName}.app_updates",
                        file,
                    )
                    activity.startActivity(
                        Intent(Intent.ACTION_VIEW)
                            .setDataAndType(apk, "application/vnd.android.package-archive")
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
                    )
                    result.success(true)
                }
            } catch (_: Exception) {
                result.error("update_unavailable", "Chưa mở được trình cài đặt. Hãy thử lại.", null)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun installedPackage(): PackageInfo =
        activity.packageManager.getPackageInfo(activity.packageName, signingFlag())

    @Suppress("DEPRECATION")
    private fun readArchive(file: File): PackageInfo? =
        activity.packageManager.getPackageArchiveInfo(file.path, signingFlag())

    @Suppress("DEPRECATION")
    private fun signingFlag(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) PackageManager.GET_SIGNING_CERTIFICATES
        else PackageManager.GET_SIGNATURES

    @Suppress("DEPRECATION")
    private fun signers(info: PackageInfo): Set<Signature> =
        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.signingInfo?.apkContentsSigners
         else info.signatures)?.toSet().orEmpty()

    @Suppress("DEPRECATION")
    private fun versionCode(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode
        else info.versionCode.toLong()

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read == -1) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    private class InvalidUpdate : Exception()
}
