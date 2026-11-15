package com.example.nostixel

import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.security.MessageDigest
import java.util.zip.CRC32
import java.util.zip.ZipEntry
import java.util.zip.ZipFile

data class ImportedRomFile(
    val romPath: String,
    val contentSha256: String,
)

data class ZipInspection(
    val archiveSha256: String,
    val entries: List<ZipRomEntry>,
)

data class ZipRomEntry(
    val index: Int,
    val name: String,
    val sizeBytes: Long,
    val cachedRomPath: String?,
)

class RomArchiveException(message: String, cause: Throwable? = null) :
    IOException(message, cause)

class RomArchiveImporter(privateRoot: File) {
    private val privateRoot = privateRoot.canonicalFile

    fun importGba(source: File): ImportedRomFile {
        requireSource(source)
        if (source.length() > MAX_ROM_BYTES) {
            throw RomArchiveException("The GBA file exceeds the 64 MiB import limit.")
        }

        val romDirectory = ensureDirectory("roms")
        val temporaryFile = File.createTempFile(".rom-import-", ".tmp", romDirectory)
        try {
            val digest = MessageDigest.getInstance("SHA-256")
            var size = 0L
            BufferedInputStream(FileInputStream(source)).use { input ->
                BufferedOutputStream(FileOutputStream(temporaryFile)).use { output ->
                    val buffer = ByteArray(BUFFER_SIZE)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        size += read
                        if (size > MAX_ROM_BYTES) {
                            throw RomArchiveException(
                                "The GBA file exceeds the 64 MiB import limit."
                            )
                        }
                        digest.update(buffer, 0, read)
                        output.write(buffer, 0, read)
                    }
                }
            }
            return publishRom(temporaryFile, digest.digest().toHex())
        } catch (error: RomArchiveException) {
            throw error
        } catch (error: IOException) {
            throw RomArchiveException("The GBA file could not be imported.", error)
        } finally {
            deleteTemporaryFile(temporaryFile)
        }
    }

    fun inspectZip(source: File): ZipInspection {
        requireSource(source)
        if (source.length() > MAX_ARCHIVE_BYTES) {
            throw RomArchiveException("The ZIP archive exceeds the 1 GiB import limit.")
        }

        return try {
            val archiveHash = sha256(source, MAX_ARCHIVE_BYTES)
            ZipFile(source).use { zip ->
                val indexedEntries = mutableListOf<Pair<Int, ZipEntry>>()
                val allEntries = zip.entries()
                var totalEntries = 0
                while (allEntries.hasMoreElements()) {
                    val entry = allEntries.nextElement()
                    totalEntries++
                    if (totalEntries > MAX_ZIP_ENTRIES) {
                        throw RomArchiveException(
                            "The ZIP archive contains more than 10,000 entries."
                        )
                    }
                    if (!entry.isDirectory && entry.name.endsWith(".gba", ignoreCase = true)) {
                        indexedEntries.add(indexedEntries.size to entry)
                    }
                }

                val cachedEntries = readManifest(archiveHash)
                val romDirectory = ensureDirectory("roms")
                val romEntries = indexedEntries.map { (index, entry) ->
                    val cached = cachedEntries[index]
                        ?.takeIf { it.sizeBytes == entry.size }
                        ?.let { cache ->
                            val rom = File(romDirectory, "${cache.contentSha256}.gba")
                            if (isValidCachedRom(rom, cache.contentSha256, entry.size)) {
                                rom.absolutePath
                            } else {
                                null
                            }
                        }
                    ZipRomEntry(
                        index = index,
                        name = displayName(entry.name),
                        sizeBytes = entry.size,
                        cachedRomPath = cached,
                    )
                }
                ZipInspection(archiveHash, romEntries)
            }
        } catch (error: RomArchiveException) {
            throw error
        } catch (error: IOException) {
            throw RomArchiveException("The ZIP archive is invalid or unreadable.", error)
        }
    }

    fun extractZipRom(
        source: File,
        archiveSha256: String,
        entryIndex: Int,
    ): ImportedRomFile {
        requireSource(source)
        if (source.length() > MAX_ARCHIVE_BYTES) {
            throw RomArchiveException("The ZIP archive exceeds the 1 GiB import limit.")
        }
        val actualArchiveHash = try {
            sha256(source, MAX_ARCHIVE_BYTES)
        } catch (error: RomArchiveException) {
            throw error
        } catch (error: IOException) {
            throw RomArchiveException("The ZIP archive is invalid or unreadable.", error)
        }
        if (!actualArchiveHash.equals(archiveSha256, ignoreCase = true)) {
            throw RomArchiveException("The ZIP archive changed after it was inspected.")
        }

        try {
            ZipFile(source).use { zip ->
                val selected = findRomEntry(zip, entryIndex)
                val entry = selected.second
                if (entry.size > MAX_ROM_BYTES) {
                    throw RomArchiveException("The selected GBA file exceeds the 64 MiB limit.")
                }

                val cached = readManifest(actualArchiveHash)[entryIndex]
                    ?.takeIf { it.sizeBytes == entry.size }
                    ?.let { cache ->
                        val path = File(
                            ensureDirectory("roms"),
                            "${cache.contentSha256}.gba",
                        )
                        if (isValidCachedRom(path, cache.contentSha256, entry.size)) {
                            ImportedRomFile(path.absolutePath, cache.contentSha256)
                        } else {
                            null
                        }
                    }
                if (cached != null) return cached

                val romDirectory = ensureDirectory("roms")
                val temporaryFile = File.createTempFile(".rom-import-", ".tmp", romDirectory)
                try {
                    val digest = MessageDigest.getInstance("SHA-256")
                    val crc = CRC32()
                    var size = 0L
                    zip.getInputStream(entry).use { input ->
                        BufferedOutputStream(FileOutputStream(temporaryFile)).use { output ->
                            val buffer = ByteArray(BUFFER_SIZE)
                            while (true) {
                                val read = input.read(buffer)
                                if (read < 0) break
                                size += read
                                if (size > MAX_ROM_BYTES) {
                                    throw RomArchiveException(
                                        "The selected GBA file exceeds the 64 MiB limit."
                                    )
                                }
                                digest.update(buffer, 0, read)
                                crc.update(buffer, 0, read)
                                output.write(buffer, 0, read)
                            }
                        }
                    }
                    if (entry.size >= 0 && size != entry.size) {
                        throw RomArchiveException("The selected GBA file is incomplete.")
                    }
                    if (entry.crc >= 0 && crc.value != entry.crc) {
                        throw RomArchiveException("The selected GBA file failed its CRC check.")
                    }
                    val contentHash = digest.digest().toHex()
                    val imported = publishRom(temporaryFile, contentHash)
                    val manifest = readManifest(actualArchiveHash).toMutableMap()
                    manifest[entryIndex] = CachedEntry(size, contentHash)
                    writeManifest(actualArchiveHash, manifest)
                    return imported
                } finally {
                    deleteTemporaryFile(temporaryFile)
                }
            }
        } catch (error: RomArchiveException) {
            throw error
        } catch (error: IOException) {
            throw RomArchiveException(
                "The selected GBA file is encrypted, corrupt, or unsupported.",
                error,
            )
        }
    }

    private fun findRomEntry(zip: ZipFile, requestedIndex: Int): Pair<Int, ZipEntry> {
        if (requestedIndex < 0) {
            throw RomArchiveException("The selected GBA entry does not exist.")
        }
        val entries = zip.entries()
        var archiveEntryCount = 0
        var romIndex = 0
        while (entries.hasMoreElements()) {
            val entry = entries.nextElement()
            archiveEntryCount++
            if (archiveEntryCount > MAX_ZIP_ENTRIES) {
                throw RomArchiveException("The ZIP archive contains more than 10,000 entries.")
            }
            if (!entry.isDirectory && entry.name.endsWith(".gba", ignoreCase = true)) {
                if (romIndex == requestedIndex) return romIndex to entry
                romIndex++
            }
        }
        throw RomArchiveException("The selected GBA entry does not exist.")
    }

    private fun publishRom(temporaryFile: File, contentHash: String): ImportedRomFile {
        val romDirectory = ensureDirectory("roms")
        val destination = File(romDirectory, "$contentHash.gba")
        if (destination.exists()) {
            if (!isValidCachedRom(destination, contentHash, temporaryFile.length())) {
                throw RomArchiveException("A stored ROM failed its content integrity check.")
            }
            temporaryFile.delete()
        } else if (!temporaryFile.renameTo(destination)) {
            if (destination.exists() &&
                isValidCachedRom(destination, contentHash, temporaryFile.length())
            ) {
                temporaryFile.delete()
            } else {
                throw RomArchiveException("The imported GBA file could not be saved.")
            }
        }
        return ImportedRomFile(destination.absolutePath, contentHash)
    }

    private fun isValidCachedRom(file: File, expectedHash: String, expectedSize: Long): Boolean {
        if (!file.isFile || file.length() != expectedSize) return false
        return sha256(file, MAX_ROM_BYTES).equals(expectedHash, ignoreCase = true)
    }

    private fun readManifest(archiveHash: String): Map<Int, CachedEntry> {
        val manifest = File(ensureDirectory("archive_index"), "$archiveHash.json")
        if (!manifest.isFile) return emptyMap()
        val text = try {
            manifest.readText(Charsets.UTF_8)
        } catch (error: IOException) {
            throw RomArchiveException("The ZIP extraction cache could not be read.", error)
        }
        if (VERSION_PATTERN.find(text)?.groupValues?.get(1)?.toIntOrNull() != MANIFEST_VERSION ||
            ARCHIVE_HASH_PATTERN.find(text)?.groupValues?.get(1) != archiveHash
        ) {
            return emptyMap()
        }
        val records = mutableMapOf<Int, CachedEntry>()
        ENTRY_PATTERN.findAll(text).forEach { match ->
            val index = match.groupValues[1].toIntOrNull() ?: return@forEach
            val size = match.groupValues[2].toLongOrNull() ?: return@forEach
            val hash = match.groupValues[3]
            if (index >= 0 && size in 0..MAX_ROM_BYTES && HASH_PATTERN.matches(hash)) {
                records[index] = CachedEntry(size, hash)
            }
        }
        return records
    }

    private fun writeManifest(archiveHash: String, entries: Map<Int, CachedEntry>) {
        val indexDirectory = ensureDirectory("archive_index")
        val destination = File(indexDirectory, "$archiveHash.json")
        val temporaryFile = File.createTempFile(".archive-index-", ".tmp", indexDirectory)
        try {
            val records = entries.toSortedMap().entries.joinToString(",") { (index, entry) ->
                """{"index":$index,"sizeBytes":${entry.sizeBytes},"contentSha256":"${entry.contentSha256}"}"""
            }
            temporaryFile.writeText(
                """{"version":$MANIFEST_VERSION,"archiveSha256":"$archiveHash","entries":[$records]}""",
                Charsets.UTF_8,
            )
            if (!replaceFileAtomically(temporaryFile, destination)) {
                throw RomArchiveException("The ZIP extraction cache could not be saved.")
            }
        } catch (error: IOException) {
            throw RomArchiveException("The ZIP extraction cache could not be saved.", error)
        } finally {
            temporaryFile.delete()
        }
    }

    private fun replaceFileAtomically(source: File, destination: File): Boolean {
        if (source.renameTo(destination)) return true
        if (!destination.exists()) return false

        val backup = File.createTempFile(".archive-index-backup-", ".tmp", destination.parentFile)
        if (!backup.delete()) {
            throw RomArchiveException("The ZIP extraction cache could not be updated.")
        }
        if (!destination.renameTo(backup)) return false
        if (source.renameTo(destination)) {
            deleteTemporaryFile(backup)
            return true
        }
        if (!backup.renameTo(destination)) {
            throw RomArchiveException("The previous ZIP extraction cache could not be restored.")
        }
        return false
    }

    private fun deleteTemporaryFile(file: File) {
        if (file.exists() && !file.delete()) {
            throw RomArchiveException("A temporary import file could not be removed.")
        }
    }

    private fun ensureDirectory(name: String): File {
        val directory = File(privateRoot, name)
        if (!directory.exists() && !directory.mkdirs()) {
            throw RomArchiveException("Private ROM storage is unavailable.")
        }
        if (!directory.isDirectory) {
            throw RomArchiveException("Private ROM storage is unavailable.")
        }
        return directory.canonicalFile
    }

    private fun requireSource(source: File) {
        if (!source.isFile || !source.canRead()) {
            throw RomArchiveException("The selected file is missing or unreadable.")
        }
    }

    private fun displayName(entryName: String): String {
        val basename = entryName.replace('\\', '/').substringAfterLast('/')
        val safeName = basename.filterNot { it.isISOControl() }.trim().take(255)
        return safeName.ifEmpty { "game.gba" }
    }

    private fun sha256(file: File, maximumBytes: Long): String {
        if (file.length() > maximumBytes) {
            throw RomArchiveException("The ZIP archive exceeds the 1 GiB import limit.")
        }
        val digest = MessageDigest.getInstance("SHA-256")
        var size = 0L
        BufferedInputStream(FileInputStream(file)).use { input ->
            val buffer = ByteArray(BUFFER_SIZE)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                size += read
                if (size > maximumBytes) {
                    throw RomArchiveException("The ZIP archive exceeds the 1 GiB import limit.")
                }
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().toHex()
    }

    private data class CachedEntry(val sizeBytes: Long, val contentSha256: String)

    private fun ByteArray.toHex(): String =
        joinToString("") { byte -> "%02x".format(byte) }

    companion object {
        private const val BUFFER_SIZE = 32 * 1024
        private const val MAX_ZIP_ENTRIES = 10_000
        private const val MAX_ROM_BYTES = 64L * 1024L * 1024L
        private const val MAX_ARCHIVE_BYTES = 1024L * 1024L * 1024L
        private const val MANIFEST_VERSION = 1
        private val VERSION_PATTERN = Regex(""""version"\s*:\s*(\d+)""")
        private val ARCHIVE_HASH_PATTERN = Regex(""""archiveSha256"\s*:\s*"([0-9a-f]{64})"""")
        private val ENTRY_PATTERN = Regex(
            """\{"index":(\d+),"sizeBytes":(\d+),"contentSha256":"([0-9a-f]{64})"\}"""
        )
        private val HASH_PATTERN = Regex("[0-9a-f]{64}")
    }
}
