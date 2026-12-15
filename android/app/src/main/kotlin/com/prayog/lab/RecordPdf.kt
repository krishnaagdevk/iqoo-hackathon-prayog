package com.prayog.lab

import android.content.Context
import android.graphics.Color
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import android.text.StaticLayout
import android.text.TextPaint
import java.io.File
import kotlin.math.max

/** One A4 page. StaticLayout shapes Devanagari correctly. */
fun writeRecordPdf(context: Context, title: String, sections: List<List<String>>, plot: List<Double>): String {
    val doc = PdfDocument()
    val page = doc.startPage(PdfDocument.PageInfo.Builder(595, 842, 1).create())
    val canvas = page.canvas
    val body = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 11f }
    val head = TextPaint(body).apply { textSize = 13f; isFakeBoldText = true }
    var y = 40f
    fun write(text: String, paint: TextPaint) {
        val layout = StaticLayout.Builder.obtain(text, 0, text.length, paint, 515).build()
        canvas.save()
        canvas.translate(40f, y)
        layout.draw(canvas)
        canvas.restore()
        y += layout.height + 6
    }
    write(title, TextPaint(head).apply { textSize = 18f })
    for ((heading, text) in sections) {
        write(heading, head)
        write(text, body)
    }
    if (plot.size > 2 && y < 700) {
        val lo = plot.minOrNull()!!
        val span = max(plot.maxOrNull()!! - lo, 1.0)
        val line = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK; strokeWidth = 1f }
        fun px(i: Int) = 40f + 515f * i / (plot.size - 1)
        fun py(v: Double) = (y + 100 - 100 * (v - lo) / span).toFloat()
        for (i in 1 until plot.size) canvas.drawLine(px(i - 1), py(plot[i - 1]), px(i), py(plot[i]), line)
    }
    doc.finishPage(page)
    val file = File(context.cacheDir, "prayog-record-${System.currentTimeMillis()}.pdf")
    file.outputStream().use(doc::writeTo)
    doc.close()
    return file.absolutePath
}
