import com.android.apksig.ApkSigner;
import com.android.apksig.ApkVerifier;
import java.io.File;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyStore;
import java.security.PrivateKey;
import java.security.cert.X509Certificate;
import java.util.Arrays;
import java.util.List;

/** Local, post-CI preview signing for Android 7+ using the Android apksig library.
 * Invoke as java -cp apksig.jar SignPreview.java INPUT OUTPUT PKCS12 PASS_FILE.
 * The signing material stays on the machine that creates the preview.
 */
class SignPreview {
    public static void main(String[] args) throws Exception {
        if (args.length != 4) throw new IllegalArgumentException("Expected INPUT OUTPUT PKCS12 PASS_FILE");
        var ks = KeyStore.getInstance("PKCS12");
        char[] pass = Files.readString(Path.of(args[3])).strip().toCharArray();
        PrivateKey key;
        try (var input = Files.newInputStream(Path.of(args[2]))) {
            ks.load(input,pass);
            key = (PrivateKey)ks.getKey("androiddebugkey",pass);
        } finally { Arrays.fill(pass,'\0'); }
        var cert = (X509Certificate)ks.getCertificate("androiddebugkey");
        var config = new ApkSigner.SignerConfig.Builder("BAYLO",key,List.of(cert)).build();
        var out = new File(args[1]);
        if (out.exists()) throw new IllegalStateException("Output already exists");
        new ApkSigner.Builder(List.of(config))
            .setV1SigningEnabled(false).setV2SigningEnabled(true)
            .setV3SigningEnabled(true).setV4SigningEnabled(false)
            .setInputApk(new File(args[0])).setOutputApk(out)
            .build().sign();
        var verify = new ApkVerifier.Builder(out).build().verify();
        if (!verify.isVerified() || !verify.isVerifiedUsingV2Scheme() ||
                !verify.getSignerCertificates().equals(List.of(cert))) {
            Files.deleteIfExists(out.toPath());
            throw new SecurityException("Signature verification failed: "+verify.getErrors());
        }
        System.out.println("Verified Android signing certificate and APK signatures (v2, v3=" +
            verify.isVerifiedUsingV3Scheme()+")");
    }
}
