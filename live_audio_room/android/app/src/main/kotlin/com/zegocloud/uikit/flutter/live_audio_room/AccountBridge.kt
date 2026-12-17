package com.zegocloud.uikit.flutter.live_audio_room

import android.app.Activity
import android.os.Build
import android.util.Base64
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.firebase.FirebaseException
import com.google.firebase.FirebaseNetworkException
import com.google.firebase.FirebaseTooManyRequestsException
import com.google.firebase.auth.*
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.UUID
import java.util.concurrent.TimeUnit
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

/** Native credentials are exchanged with Firebase here. No ID token, OTP
 * challenge handle, salt or password verifier crosses back into the UI. */
class AccountBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val channel = MethodChannel(messenger, "com.baylo.social/account")
    private val local = activity.getSharedPreferences("baylo_device_profiles_v1", 0)
    private val connection = FirebasePreview.connect(activity)
    private val auth = connection.app?.let { FirebaseAuth.getInstance(it) }
    private val webId = connection.webId
    private var challenge: String? = null
    private var requestedAt = -60000L
    private var generation = 0
    private var signedInLocal: String? = null
    private val manager by lazy { CredentialManager.create(activity) }

    init { channel.setMethodCallHandler(::handle) }

    fun dispose() {
        generation++
        challenge = null
        scope.cancel()
        channel.setMethodCallHandler(null)
    }

    private fun problem(result: MethodChannel.Result, failure: Exception?) {
        val text = when (failure) {
            is FirebaseNetworkException -> "Bağlantını kontrol edip tekrar dene."
            is FirebaseAuthUserCollisionException -> "Bu e-posta kayıtlı. Giriş yapmayı dene."
            is FirebaseTooManyRequestsException -> "Çok fazla deneme oldu. Bir süre sonra tekrar dene."
            is androidx.credentials.exceptions.NoCredentialException -> "Önce bu telefona bir Google hesabı ekle."
            is GetCredentialCancellationException -> "Google ile giriş iptal edildi."
            is FirebaseAuthWeakPasswordException -> "Daha güçlü bir şifre seç."
            is FirebaseAuthInvalidCredentialsException -> "Bilgiler veya doğrulama kodu geçersiz."
            else -> "İşlem tamamlanamadı. Giriş yöntemini ve bağlantını kontrol et."
        }
        result.error("auth",text,null)
    }

    private fun signedIn(result: MethodChannel.Result, user: FirebaseUser?) {
        if (user == null) return problem(result,null)
        result.success(mapOf("id" to "firebase_${user.uid}",
            "name" to (user.displayName?.takeIf { it.isNotBlank() } ?: "Oyuncu"),
            "email" to (user.email ?: "")))
    }

    private fun handle(call: MethodCall,result: MethodChannel.Result) {
        val email = call.argument<String>("email")?.trim()?.lowercase().orEmpty()
        val password = call.argument<String>("password").orEmpty()
        val name = call.argument<String>("name")?.trim()?.take(32).orEmpty()
        val client = auth
        if (call.method == "status") {
            result.success(mapOf("invalid" to connection.invalid, "cloud" to (client!=null), "google" to (client!=null && !webId.isNullOrBlank()),
                "phone" to (client!=null && BuildConfig.ALLOW_SMS)))
            return
        }
        if (call.method == "logout") {
            client?.signOut()
            signedInLocal = null
            challenge = null
            generation++
            scope.launch {
                if (client!=null) runCatching { manager.clearCredentialState(ClearCredentialStateRequest()) }
                result.success(null)
            }
            return
        }
        if (connection.invalid) {
            result.error("config","Hesap bağlantısı bozuk. Güncel BAYLO sürümünü yükle.",null)
            return
        }
        if (client == null) {
            when (call.method) {
                "register","login" -> localAuth(call.method=="register",email,password,name,result)
                "rename" -> {
                    val key = signedInLocal
                    if (key==null || name.length < 2) return problem(result,null)
                    local.edit().putString("$key.name",name).apply()
                    result.success(null)
                }
                else -> result.error("unconfigured","Firebase projesi bağlı değil.",null)
            }
            return
        }
        client.setLanguageCode("tr")
        when(call.method) {
            "register" -> client.createUserWithEmailAndPassword(email,password).addOnCompleteListener(activity) { task ->
                val user = client.currentUser
                if (!task.isSuccessful || user==null) problem(result,task.exception)
                else user.updateProfile(UserProfileChangeRequest.Builder().setDisplayName(name).build())
                    .addOnCompleteListener(activity) {
                        user.sendEmailVerification().addOnCompleteListener(activity) { sent ->
                            client.signOut()
                            if(sent.isSuccessful) result.success(null)
                            else result.error("mail","Hesap açıldı. Doğrulama iletisi için tekrar giriş yap.",null)
                        }
                    }
            }
            "login" -> client.signInWithEmailAndPassword(email,password).addOnCompleteListener(activity) { task ->
                val user = client.currentUser
                if(!task.isSuccessful || user==null) problem(result,task.exception)
                else if(!user.isEmailVerified) {
                    user.sendEmailVerification().addOnCompleteListener(activity) {
                        client.signOut()
                        result.error("verify","Giriş için e-postandaki doğrulama bağlantısını aç.",null)
                    }
                } else signedIn(result,user)
            }
            "reset" -> client.sendPasswordResetEmail(email).addOnCompleteListener(activity) {
                if(it.isSuccessful) result.success(null) else problem(result,it.exception)
            }
            "rename" -> {
                val user = client.currentUser ?: return problem(result,null)
                user.updateProfile(UserProfileChangeRequest.Builder().setDisplayName(name).build())
                    .addOnCompleteListener(activity) {
                        if(it.isSuccessful)result.success(null) else problem(result,it.exception)
                    }
            }
            "google" -> scope.launch {
                try {
                    val id = webId ?: return@launch result.error("config","Google istemcisi bağlı değil.",null)
                    val option = GetSignInWithGoogleOption.Builder(id).build()
                    val request = GetCredentialRequest.Builder().addCredentialOption(option).build()
                    val item = manager.getCredential(activity,request).credential
                    if (item !is CustomCredential || item.type != GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL)
                        return@launch problem(result,null)
                    val google = GoogleIdTokenCredential.createFrom(item.data)
                    client.signInWithCredential(GoogleAuthProvider.getCredential(google.idToken,null))
                        .addOnCompleteListener(activity) {
                            if(it.isSuccessful) signedIn(result,client.currentUser) else problem(result,it.exception)
                        }
                } catch (e:Exception) { problem(result,e) }
            }
            "send" -> {
                val phone=call.argument<String>("phone").orEmpty()
                if (!BuildConfig.ALLOW_SMS || !Regex("""\+[1-9]\d{7,14}""").matches(phone))
                    return result.error("sms","SMS gönderimi kapalı veya numara geçersiz.",null)
                val now=android.os.SystemClock.elapsedRealtime()
                if(now-requestedAt<60000L) return result.error("wait","Yeni kod için 60 saniye bekle.",null)
                requestedAt=now
                sendCode(client,phone,result)
            }
            "cancel" -> {
                generation++
                challenge=null
                result.success(null)
            }
            "verify" -> {
                val code=call.argument<String>("code").orEmpty()
                val verification=challenge
                if(verification==null || !Regex("""[0-9]{6}""").matches(code))
                    return result.error("otp","Altı haneli kodu kontrol et.",null)
                val current=generation
                client.signInWithCredential(PhoneAuthProvider.getCredential(verification,code))
                    .addOnCompleteListener(activity) {
                        if(!it.isSuccessful || current!=generation) problem(result,it.exception)
                        else {
                            challenge=null
                            signedIn(result,client.currentUser)
                        }
                    }
            }
            else -> result.notImplemented()
        }
    }

    private fun sendCode(client:FirebaseAuth,phone:String,result:MethodChannel.Result){
        val current=++generation
        challenge=null
        var answered=false
        fun currentRequest() = current==generation && !answered
        val watchdog=scope.launch {
            delay(90000)
            if(currentRequest()) {
                answered=true
                result.error("timeout","SMS isteği zaman aşımına uğradı.",null)
            }
        }
        val callback=object:PhoneAuthProvider.OnVerificationStateChangedCallbacks() {
            override fun onVerificationFailed(e:FirebaseException) {
                if(!currentRequest())return
                answered=true
                watchdog.cancel()
                problem(result,e)
            }
            override fun onCodeSent(id:String,token:PhoneAuthProvider.ForceResendingToken) {
                if(!currentRequest())return
                answered=true
                watchdog.cancel()
                challenge=id
                result.success(null)
            }
            override fun onVerificationCompleted(credential:PhoneAuthCredential) {
                // Automatic instant verification can arrive before codeSent.
                // Once codeSent arrived we leave the six-digit form in control.
                if(!currentRequest())return
                answered=true
                watchdog.cancel()
                client.signInWithCredential(credential).addOnCompleteListener(activity) {
                    if(it.isSuccessful && current==generation) signedIn(result,client.currentUser)
                    else problem(result,it.exception)
                }
            }
        }
        try {
            PhoneAuthProvider.verifyPhoneNumber(PhoneAuthOptions.newBuilder(client)
                .setActivity(activity).setPhoneNumber(phone).setTimeout(60L,TimeUnit.SECONDS)
                .setCallbacks(callback).build())
        } catch (error:Exception) {
            if(currentRequest()){answered=true;watchdog.cancel();problem(result,error)}
        }
    }

    private fun encode(data:ByteArray)=Base64.encodeToString(data,Base64.NO_WRAP)
    private fun decode(data:String)=Base64.decode(data,Base64.NO_WRAP)

    // A device profile never claims ownership of the supplied email address.
    private fun localAuth(create:Boolean,email:String,password:String,name:String,result:MethodChannel.Result) {
        if(email.isBlank()||email.length>254||password.length !in 8..128 || (create && name.length<2))
            return result.error("invalid","Giriş bilgilerini kontrol et.",null)
        scope.launch {
            try {
                val key=encode(MessageDigest.getInstance("SHA-256").digest(email.toByteArray()))
                val id=local.getString("$key.id",null)
                if(create && id!=null) return@launch result.error("exists","Bu cihazda kayıtlı. Giriş yap.",null)
                val salt=local.getString("$key.salt",null)?.let(::decode) ?: ByteArray(24).also { SecureRandom().nextBytes(it) }
                val algorithm=local.getString("$key.algorithm",null)
                    ?: if(Build.VERSION.SDK_INT>=26) "PBKDF2WithHmacSHA256" else "PBKDF2WithHmacSHA1"
                val hash=withContext(Dispatchers.Default) {
                    val spec=PBEKeySpec(password.toCharArray(),salt,600000,256)
                    try { SecretKeyFactory.getInstance(algorithm).generateSecret(spec).encoded }
                    finally { spec.clearPassword() }
                }
                val profileId=id ?: "device_"+UUID.randomUUID().toString()
                if(create) {
                    val saved=withContext(Dispatchers.IO) {
                        local.edit().putString("$key.id",profileId).putString("$key.name",name)
                            .putString("$key.salt",encode(salt)).putString("$key.hash",encode(hash))
                            .putString("$key.algorithm",algorithm).commit()
                    }
                    if(!saved)return@launch result.error("io","Kayıt yapılamadı.",null)
                } else {
                    val check=local.getString("$key.hash",null)?.let(::decode)
                    if(id==null || check==null || !MessageDigest.isEqual(hash,check))
                        return@launch result.error("invalid","E-posta veya şifre hatalı.",null)
                }
                signedInLocal=key
                result.success(mapOf("id" to profileId,"name" to local.getString("$key.name","Oyuncu"),"email" to email))
            } catch(e:Exception) { problem(result,e) }
        }
    }
}
