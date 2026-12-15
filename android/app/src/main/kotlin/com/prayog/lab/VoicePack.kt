package com.prayog.lab

import android.content.Context
import android.content.Intent
import android.os.Build
import android.speech.ModelDownloadListener
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.plugin.common.MethodChannel

object VoicePack {
    private fun intent(tag: String) = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        .putExtra(RecognizerIntent.EXTRA_LANGUAGE, tag)

    private fun has(list: List<String>, tag: String) = list.any { it.equals(tag, ignoreCase = true) }

    fun check(context: Context, tag: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 || !SpeechRecognizer.isOnDeviceRecognitionAvailable(context)) {
            result.success("unknown")
            return
        }
        val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
        recognizer.checkRecognitionSupport(intent(tag), context.mainExecutor, object : RecognitionSupportCallback {
            override fun onSupportResult(support: RecognitionSupport) {
                recognizer.destroy()
                result.success(
                    when {
                        has(support.installedOnDeviceLanguages, tag) -> "installed"
                        has(support.supportedOnDeviceLanguages, tag) || has(support.pendingOnDeviceLanguages, tag) -> "missing"
                        else -> "unsupported"
                    }
                )
            }

            override fun onError(error: Int) {
                recognizer.destroy()
                result.success("unknown")
            }
        })
    }

    fun download(context: Context, tag: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 || !SpeechRecognizer.isOnDeviceRecognitionAvailable(context)) {
            result.success("unsupported")
            return
        }
        val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
        var replied = false
        fun reply(text: String) {
            if (replied) return
            replied = true
            recognizer.destroy()
            result.success(text)
        }
        if (Build.VERSION.SDK_INT >= 34) {
            recognizer.triggerModelDownload(intent(tag), context.mainExecutor, object : ModelDownloadListener {
                override fun onProgress(completedPercent: Int) {}
                override fun onSuccess() = reply("done")
                override fun onScheduled() = reply("scheduled")
                override fun onError(error: Int) = reply("failed")
            })
        } else {
            recognizer.triggerModelDownload(intent(tag))
            reply("scheduled")
        }
    }
}
