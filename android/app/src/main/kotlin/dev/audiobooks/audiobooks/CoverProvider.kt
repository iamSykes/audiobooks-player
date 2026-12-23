package dev.audiobooks.audiobooks

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import java.io.File
import java.io.FileNotFoundException

/**
 * Lets Android Auto show covers. It gives out cover images and nothing else:
 * account/covers/book/version.img
 */
class CoverProvider : ContentProvider() {
    override fun onCreate() = true

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val parts = uri.pathSegments
        if (mode != "r" || parts.size != 4 || parts[1] != "covers" || !parts[3].endsWith(".img")) {
            throw FileNotFoundException()
        }
        val root = context!!.filesDir.canonicalFile
        val file = File(root, parts.joinToString("/")).canonicalFile
        // A part can contain "../", so look at where it really ends up.
        val inside = file.path.removePrefix(root.path + "/").split("/")
        if (inside != parts || !file.isFile) throw FileNotFoundException()
        return ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun getType(uri: Uri) = "image/*"
    override fun query(uri: Uri, p: Array<String>?, s: String?, a: Array<String>?, o: String?): Cursor? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun update(uri: Uri, values: ContentValues?, s: String?, a: Array<String>?) = 0
    override fun delete(uri: Uri, s: String?, a: Array<String>?) = 0
}
