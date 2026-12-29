package com.example.tmdealer_mobile

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "tmdealer.otp_sms"
        private const val CONSENT_REQUEST_CODE = 4107
    }

    private var channel: MethodChannel? = null
    private var receiverRegistered = false
    private var userConsentActive = false

    private val smsReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action != SmsRetriever.SMS_RETRIEVED_ACTION) return
            val status = if (Build.VERSION.SDK_INT >= 33) {
                intent.getParcelableExtra(SmsRetriever.EXTRA_STATUS, Status::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra<Status>(SmsRetriever.EXTRA_STATUS)
            } ?: return
            when (status.statusCode) {
                CommonStatusCodes.SUCCESS -> {
                    val consentIntent = if (Build.VERSION.SDK_INT >= 33) {
                        intent.getParcelableExtra(SmsRetriever.EXTRA_CONSENT_INTENT, Intent::class.java)
                    } else {
                        @Suppress("DEPRECATION")
                        intent.getParcelableExtra<Intent>(SmsRetriever.EXTRA_CONSENT_INTENT)
                    }
                    val message = intent.getStringExtra(SmsRetriever.EXTRA_SMS_MESSAGE)
                    if (userConsentActive) {
                        if (consentIntent != null) startActivityForResult(consentIntent, CONSENT_REQUEST_CODE) else emitError("missing_consent_intent")
                    } else if (!message.isNullOrBlank()) {
                        emitSms(message)
                    } else {
                        emitError("empty_sms")
                    }
                }
                CommonStatusCodes.TIMEOUT -> {
                    stopSmsListener()
                    emitError("timeout")
                }
                else -> {
                    stopSmsListener()
                    emitError("sms_status_${status.statusCode}")
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                // The current backend SMS has no app hash, so User Consent is the active path.
                "startUserConsent" -> startUserConsent(result)
                // Kept for a future SMS template that includes the Android app hash.
                "startRetriever" -> startRetriever(result)
                "stopSmsListener" -> {
                    stopSmsListener()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun registerSmsReceiver() {
        if (receiverRegistered) return
        val filter = IntentFilter(SmsRetriever.SMS_RETRIEVED_ACTION)
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(smsReceiver, filter, SmsRetriever.SEND_PERMISSION, null, Context.RECEIVER_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(smsReceiver, filter, SmsRetriever.SEND_PERMISSION, null)
        }
        receiverRegistered = true
    }

    private fun startUserConsent(result: MethodChannel.Result) {
        userConsentActive = true
        registerSmsReceiver()
        SmsRetriever.getClient(this).startSmsUserConsent(null)
            .addOnSuccessListener { result.success(null) }
            .addOnFailureListener {
                stopSmsListener()
                result.error("SMS_CONSENT_UNAVAILABLE", "SMS User Consent is unavailable", null)
            }
    }

    private fun startRetriever(result: MethodChannel.Result) {
        userConsentActive = false
        registerSmsReceiver()
        SmsRetriever.getClient(this).startSmsRetriever()
            .addOnSuccessListener { result.success(null) }
            .addOnFailureListener {
                stopSmsListener()
                result.error("SMS_RETRIEVER_UNAVAILABLE", "SMS Retriever is unavailable", null)
            }
    }

    private fun stopSmsListener() {
        if (receiverRegistered) unregisterReceiver(smsReceiver)
        receiverRegistered = false
        userConsentActive = false
    }

    private fun emitSms(message: String) {
        channel?.invokeMethod("otpCode", message)
    }

    private fun emitError(code: String) {
        channel?.invokeMethod("otpSmsError", code)
    }

    override fun onDestroy() {
        stopSmsListener()
        super.onDestroy()
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != CONSENT_REQUEST_CODE) return
        stopSmsListener()
        if (resultCode != Activity.RESULT_OK) {
            emitError("consent_denied")
            return
        }
        val message = data?.getStringExtra(SmsRetriever.EXTRA_SMS_MESSAGE)
        if (message.isNullOrBlank()) emitError("empty_sms") else emitSms(message)
    }
}
