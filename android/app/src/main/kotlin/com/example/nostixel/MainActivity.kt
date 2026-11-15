package com.example.nostixel

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ROM_IMPORT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            val arguments = call.arguments as? Map<*, *>
            val sourcePath = arguments?.get("sourcePath") as? String
            if (sourcePath.isNullOrBlank()) {
                result.error("invalid_arguments", "A source file path is required.", null)
                return@setMethodCallHandler
            }

            when (call.method) {
                "importGba" -> runImport(result, "importGba") {
                    RomArchiveImporter(filesDir).importGba(File(sourcePath)).toMap()
                }
                "inspectZip" -> runImport(result, "inspectZip") {
                    RomArchiveImporter(filesDir).inspectZip(File(sourcePath)).toMap()
                }
                "extractZipRom" -> {
                    val archiveSha256 = arguments["archiveSha256"] as? String
                    val entryIndex = arguments["entryIndex"] as? Int
                    if (archiveSha256.isNullOrBlank() || entryIndex == null) {
                        result.error(
                            "invalid_arguments",
                            "The ZIP selection is incomplete.",
                            null,
                        )
                    } else {
                        runImport(result, "extractZipRom") {
                            RomArchiveImporter(filesDir).extractZipRom(
                                File(sourcePath),
                                archiveSha256,
                                entryIndex,
                            ).toMap()
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun runImport(
        result: MethodChannel.Result,
        method: String,
        operation: () -> Map<String, Any?>,
    ) {
        ioExecutor.execute {
            try {
                val value = operation()
                mainHandler.post { result.success(value) }
            } catch (error: RomArchiveException) {
                val code = when (method) {
                    "inspectZip" -> "invalid_archive"
                    "extractZipRom" -> "unsupported_rom"
                    else -> "invalid_rom"
                }
                mainHandler.post { result.error(code, error.message, null) }
            } catch (error: IOException) {
                mainHandler.post {
                    result.error("import_failed", "The selected file could not be imported.", null)
                }
            } catch (error: Exception) {
                mainHandler.post {
                    result.error(
                        "import_failed",
                        "An unexpected error occurred while importing the ROM.",
                        null,
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        ioExecutor.shutdown()
        super.onDestroy()
    }

    companion object {
        private const val ROM_IMPORT_CHANNEL = "com.example.nostixel/rom_import"
    }
}

private fun ImportedRomFile.toMap(): Map<String, Any?> = mapOf(
    "romPath" to romPath,
    "contentSha256" to contentSha256,
)

private fun ZipInspection.toMap(): Map<String, Any?> = mapOf(
    "archiveSha256" to archiveSha256,
    "entries" to entries.map { entry ->
        mapOf(
            "index" to entry.index,
            "name" to entry.name,
            "sizeBytes" to entry.sizeBytes,
            "cachedRomPath" to entry.cachedRomPath,
        )
    },
)
