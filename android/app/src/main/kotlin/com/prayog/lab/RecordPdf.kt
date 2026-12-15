package com.prayog.lab

import android.content.Context
import android.graphics.Color
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import android.text.StaticLayout
import android.text.TextPaint
import java.io.File
import kotlin.math.max

private const val LEFT = 40f
private const val WIDTH = 515
private const val BOTTOM = 800f
private const val PLOT_HEIGHT = 100f

/** A4 pages. StaticLayout shapes Devanagari correctly. A new page starts when the next block would not fit. */
fun writeRecordPdf(
    context: Context, title: String, sections: List<List<String>>, plot: List<Double>, plotAfter: Int,
    xLabel: String, yLabel: String,
): String {
    val doc = PdfDocument()
    var number = 1
    var page = doc.startPage(PdfDocument.PageInfo.Builder(595, 842, number).create())
    var y = 40f
    val body = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 11f }
    val head = TextPaint(body).apply { textSize = 13f; isFakeBoldText = true }
    val small = TextPaint(body).apply { textSize = 9f }

    fun newPage() {
        doc.finishPage(page)
        number++
        page = doc.startPage(PdfDocument.PageInfo.Builder(595, 842, number).create())
        y = 40f
    }

    fun write(text: String, paint: TextPaint) {
        val layout = StaticLayout.Builder.obtain(text, 0, text.length, paint, WIDTH).build()
        if (y + layout.height > BOTTOM && y > 40f) newPage()
        page.canvas.save()
        page.canvas.translate(LEFT, y)
        layout.draw(page.canvas)
        page.canvas.restore()
        y += layout.height + 6
    }

    fun drawPlot() {
        if (plot.size < 3) return
        if (y + PLOT_HEIGHT + 40 > BOTTOM) newPage()
        if (yLabel.isNotEmpty()) write(yLabel, small)
        val lo = plot.minOrNull()!!
        val span = max(plot.maxOrNull()!! - lo, 1.0)
        val line = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK; strokeWidth = 1f }
        val top = y
        fun px(i: Int) = LEFT + WIDTH * i / (plot.size - 1)
        fun py(v: Double) = (top + PLOT_HEIGHT - PLOT_HEIGHT * (v - lo) / span).toFloat()
        for (i in 1 until plot.size) page.canvas.drawLine(px(i - 1), py(plot[i - 1]), px(i), py(plot[i]), line)
        y += PLOT_HEIGHT + 10
        if (xLabel.isNotEmpty()) write(xLabel, small)
    }

    write(title, TextPaint(head).apply { textSize = 18f })
    sections.forEachIndexed { index, (heading, text) ->
        write(heading, head)
        for (line in text.split("\n")) write(line, body) // line by line, so a long table can run onto the next page
        if (index == plotAfter) drawPlot()
    }
    doc.finishPage(page)
    val file = File(context.cacheDir, "prayog-record-${System.currentTimeMillis()}.pdf")
    file.outputStream().use(doc::writeTo)
    doc.close()
    return file.absolutePath
}
