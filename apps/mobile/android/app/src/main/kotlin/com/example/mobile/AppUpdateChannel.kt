package com.example.mobile

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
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
    private var pendingPermissionRequest: PendingNotificationRequest? = null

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
                    "showUpdateNotification" -> showUpdateNotification(call, result)
                    "cancelUpdateNotification" -> cancelUpdateNotification(result)
                    else -> result.notImplemented()
                }
            } catch (_: InvalidUpdate) {
                result.error("invalid_update", "APK không khớp với phiên bản hoặc chữ ký của LingoRoad.", null)
            } catch (_: Exception) {
                result.error("update_unavailable", "Chưa mở được trình cài đặt. Hãy thử lại.", null)
            }
        }
    }

    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != UPDATE_NOTIFICATION_PERMISSION_REQUEST_CODE) return false
        val pending = pendingPermissionRequest ?: return true
        pendingPermissionRequest = null
        try {
            val manager =
                activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val granted = if (Build.VERSION.SDK_INT >= 33) {
                activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                    PackageManager.PERMISSION_GRANTED
            } else {
                true
            }
            if (granted && manager.areNotificationsEnabled()) {
                postSystemNotification(manager, pending.version, pending.downloadSize)
                pending.result.success(true)
            } else {
                pending.result.success(false)
            }
        } catch (_: Exception) {
            pending.result.success(false)
        }
        return true
    }

    fun dispose() {
        val pending = pendingPermissionRequest
        pendingPermissionRequest = null
        pending?.result?.success(false)
    }

    private fun showUpdateNotification(call: MethodCall, result: MethodChannel.Result) {
        val version = call.argument<String>("version")?.trim().orEmpty()
        val downloadSize = call.argument<String>("downloadSize")?.trim().orEmpty()
        if (version.isEmpty()) {
            result.success(false)
            return
        }
        activity.runOnUiThread {
            try {
                if (activity.isFinishing || activity.isDestroyed) {
                    result.success(false)
                    return@runOnUiThread
                }
                val manager =
                    activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (Build.VERSION.SDK_INT >= 33 &&
                    activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                    PackageManager.PERMISSION_GRANTED
                ) {
                    val prefs =
                        activity.getSharedPreferences(UPDATE_PREFS_NAME, Context.MODE_PRIVATE)
                    val alreadyAsked = prefs.getBoolean(KEY_UPDATE_NOTIF_PERMISSION_ASKED, false)
                    if (!alreadyAsked) {
                        prefs.edit().putBoolean(KEY_UPDATE_NOTIF_PERMISSION_ASKED, true).apply()
                        pendingPermissionRequest?.result?.success(false)
                        pendingPermissionRequest =
                            PendingNotificationRequest(version, downloadSize, result)
                        activity.requestPermissions(
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            UPDATE_NOTIFICATION_PERMISSION_REQUEST_CODE,
                        )
                    } else {
                        result.success(false)
                    }
                    return@runOnUiThread
                }
                if (!manager.areNotificationsEnabled()) {
                    result.success(false)
                    return@runOnUiThread
                }
                postSystemNotification(manager, version, downloadSize)
                result.success(true)
            } catch (_: Exception) {
                result.success(false)
            }
        }
    }

    private fun cancelUpdateNotification(result: MethodChannel.Result) {
        try {
            val manager =
                activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(UPDATE_NOTIFICATION_ID)
        } catch (_: Exception) {
            // Best-effort cancellation.
        }
        result.success(null)
    }

    private fun postSystemNotification(
        manager: NotificationManager,
        version: String,
        downloadSize: String,
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                UPDATE_CHANNEL_ID,
                "Cập nhật phiên bản mới",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Thông báo khi LingoRoad có phiên bản mới để cài đặt"
            }
            manager.createNotificationChannel(channel)
        }

        val openIntent = Intent(activity, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(ReminderAlarmReceiver.EXTRA_NOTIFICATION_TARGET, TARGET_APP_UPDATE)
        }
        val pendingIntent = PendingIntent.getActivity(
            activity,
            UPDATE_NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val title = "Đã có phiên bản mới v$version"
        val body = if (downloadSize.isNotEmpty()) {
            "Bấm để tải và cài đặt LingoRoad v$version ($downloadSize)."
        } else {
            "Bấm để tải và cài đặt LingoRoad v$version."
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(activity, UPDATE_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(activity)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        manager.notify(UPDATE_NOTIFICATION_ID, notification)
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

    private data class PendingNotificationRequest(
        val version: String,
        val downloadSize: String,
        val result: MethodChannel.Result,
    )

    private class InvalidUpdate : Exception()

    companion object {
        private const val UPDATE_PREFS_NAME = "lingoroad_app_updates"
        private const val KEY_UPDATE_NOTIF_PERMISSION_ASKED = "update_notif_permission_asked"
        private const val UPDATE_CHANNEL_ID = "lingoroad_app_updates"
        private const val TARGET_APP_UPDATE = "APP_UPDATE"
        private const val UPDATE_NOTIFICATION_ID = 4201
        private const val UPDATE_NOTIFICATION_PERMISSION_REQUEST_CODE = 4108
    }
}
