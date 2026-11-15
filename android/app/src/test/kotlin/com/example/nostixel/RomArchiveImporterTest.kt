package com.example.nostixel

import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.assertThrows
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class RomArchiveImporterTest {
    @get:Rule
    val temporaryFolder = TemporaryFolder()

    @Test
    fun `imports identical GBA bytes to one content path`() {
        val privateRoot = temporaryFolder.newFolder("private")
        val importer = RomArchiveImporter(privateRoot)
        val romBytes = byteArrayOf(1, 2, 3, 4)
        val firstSource = sourceFile("first.gba", romBytes)
        val secondSource = sourceFile("second.gba", romBytes)

        val first = importer.importGba(firstSource)
        val second = importer.importGba(secondSource)

        assertEquals(first.romPath, second.romPath)
        assertEquals(first.contentSha256, second.contentSha256)
        assertArrayEquals(romBytes, File(first.romPath).readBytes())
        assertTrue(File(first.romPath).canonicalPath.startsWith(
            File(privateRoot, "roms").canonicalPath + File.separator
        ))
    }

    @Test
    fun `inspection lists only GBA entries`() {
        val importer = importer()
        val source = archiveFile(
            "games.zip",
            "one.gba" to byteArrayOf(1),
            "notes.txt" to byteArrayOf(2),
            "folder/two.GBA" to byteArrayOf(3),
        )

        val inspection = importer.inspectZip(source)

        assertEquals(listOf("one.gba", "two.GBA"), inspection.entries.map { it.name })
        assertEquals(listOf(0, 1), inspection.entries.map { it.index })
        assertEquals(listOf(1L, 1L), inspection.entries.map { it.sizeBytes })
    }

    @Test
    fun `inspection reports no supported ROM`() {
        val importer = importer()
        val source = archiveFile("notes.zip", "readme.txt" to byteArrayOf(1))

        val inspection = importer.inspectZip(source)

        assertTrue(inspection.entries.isEmpty())
    }

    @Test
    fun `extracts only selected entry despite traversal-looking name`() {
        val privateRoot = temporaryFolder.newFolder("private")
        val importer = RomArchiveImporter(privateRoot)
        val romBytes = byteArrayOf(8, 7, 6)
        val source = archiveFile(
            "traversal.zip",
            "../escaped.gba" to romBytes,
        )
        val inspection = importer.inspectZip(source)

        val imported = importer.extractZipRom(
            source,
            inspection.archiveSha256,
            inspection.entries.single().index,
        )

        val romRoot = File(privateRoot, "roms").canonicalFile
        assertTrue(File(imported.romPath).canonicalPath.startsWith(
            romRoot.path + File.separator
        ))
        assertArrayEquals(romBytes, File(imported.romPath).readBytes())
        assertFalse(File(temporaryFolder.root, "escaped.gba").exists())
    }

    @Test
    fun `preserves the source archive`() {
        val importer = importer()
        val source = archiveFile("preserve.zip", "game.gba" to byteArrayOf(4, 5))
        val originalBytes = source.readBytes()
        val inspection = importer.inspectZip(source)

        importer.extractZipRom(
            source,
            inspection.archiveSha256,
            inspection.entries.single().index,
        )

        assertArrayEquals(originalBytes, source.readBytes())
    }

    @Test
    fun `reuses a verified cached entry for an unchanged archive`() {
        val importer = importer()
        val source = archiveFile("cached.zip", "game.gba" to byteArrayOf(4, 5))
        val inspection = importer.inspectZip(source)
        val imported = importer.extractZipRom(
            source,
            inspection.archiveSha256,
            inspection.entries.single().index,
        )

        val cachedInspection = importer.inspectZip(source)

        assertEquals(imported.romPath, cachedInspection.entries.single().cachedRomPath)
    }

    @Test
    fun `keeps cache records for each extracted entry in one archive`() {
        val importer = importer()
        val source = archiveFile(
            "multiple.zip",
            "first.gba" to byteArrayOf(1),
            "second.gba" to byteArrayOf(2),
        )
        val inspection = importer.inspectZip(source)

        importer.extractZipRom(source, inspection.archiveSha256, 0)
        importer.extractZipRom(source, inspection.archiveSha256, 1)

        val cachedEntries = importer.inspectZip(source).entries
        assertTrue(cachedEntries.all { it.cachedRomPath != null })
        assertArrayEquals(byteArrayOf(1), File(cachedEntries[0].cachedRomPath!!).readBytes())
        assertArrayEquals(byteArrayOf(2), File(cachedEntries[1].cachedRomPath!!).readBytes())
    }

    @Test
    fun `changed archive invalidates its manifest`() {
        val importer = importer()
        val source = archiveFile("changing.zip", "game.gba" to byteArrayOf(1))
        val firstInspection = importer.inspectZip(source)
        importer.extractZipRom(
            source,
            firstInspection.archiveSha256,
            firstInspection.entries.single().index,
        )
        source.writeBytes(archiveBytes("game.gba" to byteArrayOf(2)))

        val changedInspection = importer.inspectZip(source)

        assertNotEquals(firstInspection.archiveSha256, changedInspection.archiveSha256)
        assertEquals(null, changedInspection.entries.single().cachedRomPath)
    }

    @Test
    fun `rejects malformed encrypted CRC-invalid and oversized input without partial output`() {
        val privateRoot = temporaryFolder.newFolder("private")
        val importer = RomArchiveImporter(privateRoot)
        val malformed = sourceFile("malformed.zip", byteArrayOf(1, 2, 3))
        assertThrows(RomArchiveException::class.java) {
            importer.inspectZip(malformed)
        }

        val encrypted = sourceFile(
            "encrypted.zip",
            withEncryptedFlag(archiveBytes("encrypted.gba" to byteArrayOf(4))),
        )
        assertThrows(RomArchiveException::class.java) {
            importer.inspectZip(encrypted)
        }

        val corrupt = sourceFile(
            "corrupt.zip",
            withCorruptPayload(archiveBytes("corrupt.gba" to byteArrayOf(5, 6))),
        )
        val corruptInspection = importer.inspectZip(corrupt)
        assertThrows(RomArchiveException::class.java) {
            importer.extractZipRom(
                corrupt,
                corruptInspection.archiveSha256,
                corruptInspection.entries.single().index,
            )
        }

        val oversized = sourceFile(
            "oversized.zip",
            withOversizedEntry(archiveBytes("large.gba" to byteArrayOf(7))),
        )
        val oversizedInspection = importer.inspectZip(oversized)
        assertThrows(RomArchiveException::class.java) {
            importer.extractZipRom(
                oversized,
                oversizedInspection.archiveSha256,
                oversizedInspection.entries.single().index,
            )
        }

        val romDirectory = File(privateRoot, "roms")
        assertTrue(
            romDirectory.listFiles().orEmpty().none {
                it.isFile && !it.name.endsWith(".gba")
            },
        )
        assertTrue(
            temporaryFolder.root.walkTopDown().none {
                it.name.endsWith(".tmp")
            },
        )
    }

    private fun importer(privateRoot: File = temporaryFolder.newFolder("private")) =
        RomArchiveImporter(privateRoot)

    private fun sourceFile(name: String, bytes: ByteArray): File =
        File(temporaryFolder.root, name).apply { writeBytes(bytes) }

    private fun archiveFile(
        name: String,
        vararg entries: Pair<String, ByteArray>,
    ): File = sourceFile(name, archiveBytes(*entries))

    private fun archiveBytes(vararg entries: Pair<String, ByteArray>): ByteArray {
        val output = ByteArrayOutputStream()
        ZipOutputStream(output).use { zip ->
            entries.forEach { (name, bytes) ->
                zip.putNextEntry(ZipEntry(name))
                zip.write(bytes)
                zip.closeEntry()
            }
        }
        return output.toByteArray()
    }

    private fun withEncryptedFlag(bytes: ByteArray): ByteArray =
        bytes.copyOf().apply {
            val localOffset = findSignature(this, 0x04034b50)
            setLittleEndianShort(this, localOffset + 6, 1)
            val centralOffset = findSignature(this, 0x02014b50)
            setLittleEndianShort(this, centralOffset + 8, 1)
        }

    private fun withCorruptPayload(bytes: ByteArray): ByteArray =
        bytes.copyOf().apply {
            val localOffset = findSignature(this, 0x04034b50)
            val fileNameLength = readLittleEndianShort(this, localOffset + 26)
            val extraLength = readLittleEndianShort(this, localOffset + 28)
            val dataOffset = localOffset + 30 + fileNameLength + extraLength
            this[dataOffset] = (this[dataOffset].toInt() xor 0x01).toByte()
        }

    private fun withOversizedEntry(bytes: ByteArray): ByteArray =
        bytes.copyOf().apply {
            val oversizedLength = 64L * 1024L * 1024L + 1L
            val localOffset = findSignature(this, 0x04034b50)
            setLittleEndianInt(this, localOffset + 22, oversizedLength)
            val centralOffset = findSignature(this, 0x02014b50)
            setLittleEndianInt(this, centralOffset + 24, oversizedLength)
        }

    private fun findSignature(bytes: ByteArray, signature: Int): Int {
        for (index in 0..bytes.size - 4) {
            val value =
                (bytes[index].toInt() and 0xff) or
                    ((bytes[index + 1].toInt() and 0xff) shl 8) or
                    ((bytes[index + 2].toInt() and 0xff) shl 16) or
                    ((bytes[index + 3].toInt() and 0xff) shl 24)
            if (value == signature) return index
        }
        throw IOException("ZIP signature not found")
    }

    private fun readLittleEndianShort(bytes: ByteArray, offset: Int): Int =
        (bytes[offset].toInt() and 0xff) or
            ((bytes[offset + 1].toInt() and 0xff) shl 8)

    private fun setLittleEndianShort(bytes: ByteArray, offset: Int, value: Int) {
        bytes[offset] = value.toByte()
        bytes[offset + 1] = (value ushr 8).toByte()
    }

    private fun setLittleEndianInt(bytes: ByteArray, offset: Int, value: Long) {
        for (index in 0..3) {
            bytes[offset + index] = (value ushr (8 * index)).toByte()
        }
    }
}
