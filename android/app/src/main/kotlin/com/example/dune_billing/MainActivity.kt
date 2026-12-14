package com.example.dune_billing

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dune_billing/whatsapp",
        ).setMethodCallHandler { call, result ->
            if (call.method != "sendPdfToWhatsApp") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val bytes = call.argument<ByteArray>("bytes")
            val filename = call.argument<String>("filename")
            if (bytes == null || filename.isNullOrBlank()) {
                result.error("invalid_invoice", "Invoice PDF data is missing.", null)
                return@setMethodCallHandler
            }

            try {
                val directory = File(cacheDir, "shared_invoices").apply { mkdirs() }
                val safeFilename = filename.replace(Regex("[^a-zA-Z0-9._-]"), "_")
                val invoiceFile = File(directory, safeFilename).apply {
                    writeBytes(bytes)
                }
                val uri: Uri = FileProvider.getUriForFile(
                    this,
                    "${applicationContext.packageName}.fileprovider",
                    invoiceFile,
                )
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = "application/pdf"
                    setPackage("com.whatsapp")
                    putExtra(Intent.EXTRA_STREAM, uri)
                    clipData = ClipData.newUri(contentResolver, safeFilename, uri)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                startActivity(intent)
                result.success(null)
            } catch (_: ActivityNotFoundException) {
                result.error(
                    "whatsapp_not_installed",
                    "Install WhatsApp to send this invoice.",
                    null,
                )
            } catch (e: Exception) {
                result.error("whatsapp_share_failed", e.message, null)
            }
        }
    }
}
