# Kurulum ve sorun giderme

## Paket seçimi

Hızlı İşlemler ve Paylaş menülerini birlikte kullanmak için **macOS-universal.zip**
ile biten paketi seçin. Atoll isteğe bağlıdır ve başlangıçta kapalıdır.
İlk kurulumda tablet için [kararlı sürümdeki APK’yı](https://github.com/Toricicim/Boox-Send/releases/latest)
kullanın. Mevcut kullanıcılar aktarım bittikten sonra her iki cihazda da
**Check for Updates** ile güncelleyebilir. Mac 1.2, Android 1.1.0 ve 1.2.0
ile uyumludur. Eşleştirmeyi, kayıt klasörünü ve kurulum kodunu koruyun.

### Atoll ile kurulum

Mevcut BOOX Send kullanıcıları Mac uygulamasını güncelleyip **BOOX → Settings →
Show Share menu transfers in Atoll** seçeneğini açabilir. Çalışan BOOX alıcısını,
eşleştirmeyi, sekiz karakterli kodu ve kayıt klasörünü koruyun.

### Gönderim ve raf

| İşlem | Sonuç |
|---|---|
| Finder → Hızlı İşlemler → Send to BOOX | Klasik aktarım penceresi açılır. |
| Atoll’da soldaki BOOX Send kutusuna bırakma veya tıklama | İlerleme çentikte görünür. |
| Finder → Paylaş → BOOX Send | Atoll ile aynı paylaşım eklentisi kullanılır. |
| Sağdaki geniş alana bırakma | Dosyalar rafta saklanır. Çentikteki sayı raftaki öğelerdir. |

Atoll seçeneği açıkken paylaşım eklentisi ayrı pencere açmaz. Atoll kapalıysa
ayrıntılara menü çubuğundan **BOOX → Show Transfer** ile ulaşabilirsiniz.

### İlk kurulum

1. Mac ve BOOX’u Bluetooth ayarlarından eşleştirin.
2. Uygulama paketini (`BOOX-Send-<sürüm>-macOS-Atoll.zip`) açın.
   `BOOX Send.app` dosyasını Uygulamalar’a taşıyıp bir kez açın. Paylaşım
   eklentisi uygulamanın içinde gelir. `Install.command` ve Finder Hızlı İşlemi
   bu pakette yer almaz. İki yolu da isteyen yeni kullanıcılar aşağıdaki
   klasik tam paketi kurabilir. Mevcut Hızlı İşleminiz güncellemede korunur.
3. Menü çubuğundan **BOOX → Settings** bölümünde tableti seçin.
   **Generate** ile kod oluşturun. **Get the BOOX receiver** bağlantısından
   `BOOX-Send-android.apk` dosyasını indirip tablete kurun.
4. Tablette aynı kodu **Save Code** ile kaydedin. **Choose Destination Folder**
   ile örneğin `Books` klasörünü seçin ve **Associate Mac as Companion Device**
   ile Mac’i onaylayın. BOOX Send için **Freeze** kapalı, **App Startup** açık olsun.
5. Atoll → Settings → Extensions içinde **Enable third-party extensions** ve
   **Allow extension live activities** seçeneklerini açın. BOOX Send ayarından
   **Show Share menu transfers in Atoll** seçeneğini açın.
6. Finder → Paylaş → BOOX Send ile deneyin. Görünmüyorsa Paylaş menüsünün
   uzantı ayarlarından etkinleştirin. Atoll 3.1.0’da soldaki kutuda
   **System Share Menu** seçip dosyayı bırakın, sonra **BOOX Send**’i seçin.
   Doğrudan BOOX Send seçimi, dosya servislerini listeleyen Atoll sürümünü
   gerektirir. [Ayrıntılı bilgi](ATOLL.md)

Aşağıdaki klasik paket, Finder Hızlı İşlemi’ni de kurmak isteyenler içindir.

## Hazır sürüm paketi

### Mac

1. `BOOX-Send-<sürüm>-macOS-universal.zip` dosyasını açın.
2. `Install.command` dosyasına çift tıklayın.
3. İstenirse yönetici parolanızı girin; uygulama `/Applications` altına,
   Finder Hızlı İşlemi `~/Library/Services` altına kurulur.
4. Apple tarafından noterlenmemiş bir geliştirme sürümünde macOS engeli çıkarsa
   `Install.command` dosyasına sağ tıklayıp **Aç** deyin. Tanımadığınız bir
   kaynaktan gelen pakette Gatekeeper’ı devre dışı bırakmayın.

### BOOX

APK dosyasını BOOX’a kopyalayıp dosya yöneticisinden açabilir veya Android
Platform Tools ile kurabilirsiniz:

```sh
adb devices
adb install -r BOOX-Send-android.apk
```

BOOX’ta **Ayarlar → Sistem Ayarları → Geliştirici seçenekleri → USB hata
ayıklama** açık olmalıdır. Menü görünmüyorsa **Cihaz hakkında → Yapım numarası**
alanına birkaç kez dokunarak geliştirici seçeneklerini etkinleştirin.

## Kaynak koddan kurulum

Gereksinimler:

- macOS 14+
- Xcode Command Line Tools (`xcode-select --install`)
- Android için JDK 17+, Android SDK 35 ve Platform Tools/`adb`
- İlk indirmede Gradle bağımlılıkları için internet erişimi

Komutlar:

```sh
./scripts/install-macos.sh
./scripts/install-boox.sh
```

Mac betiği çalıştığı mimariyi derler. Yayın paketi betiği Apple Silicon ve Intel
dilimlerini birleştirerek evrensel uygulama oluşturur.

## Finder menüsü görünmüyor

1. Normal bir dosyaya sağ tıkladığınızdan emin olun; klasör seçmek desteklenmez.
2. **Hızlı İşlemler** alt menüsünü kontrol edin.
3. **Sistem Ayarları → Genel → Giriş Öğeleri ve Genişletmeler → Finder** altında
   `Send to BOOX` seçeneğini açın.
4. Aşağıdaki komutla servisi yeniden kaydedin:

   ```sh
   /System/Library/CoreServices/pbs -flush
   /System/Library/CoreServices/pbs -update
   ```

5. Gerekirse Finder’ı kapatıp yeniden açın veya oturumu kapatıp açın.

## BOOX uyanmıyor veya aktarım başlamıyor

- İki cihazın Bluetooth ayarlarında birbirine eşleştirilmiş olduğunu kontrol
  edin.
- Mac uygulamasındaki BOOX adresi ile BOOX’taki Companion association aynı
  cihazları göstermelidir.
- Sekiz karakterli kod iki tarafta birebir aynı olmalıdır.
- BOOX’ta uygulama Freeze kapalı, App Startup açık olmalıdır.
- Cihaz tamamen kapalıysa Bluetooth onu açamaz. Otomatik kapanmayı kapatın.
- İlk association sırasında konum hizmetlerinin geçici olarak açık olması bazı
  BOOX firmware sürümlerinde gerekebilir; uygulama konum verisi istemez.

## Kuyruk ve tekrar deneme

Başarısız işler `~/Library/Application Support/BOOX Send/Queue` altında tutulur.
Mac menü çubuğundaki **BOOX → Retry** ile yeniden gönderilir. `--purge`
seçenekli kaldırma dışında kurulum güncellemesi bu kuyruğu korur.

## Log toplama

Mac:

```sh
log stream --predicate 'subsystem == "com.aliumutaltas.BooxSend"'
```

BOOX:

```sh
adb logcat -s BooxSend
adb shell dumpsys activity services com.aliumutaltas.booxsend
```

Hata raporuna kurulum kodu, Bluetooth adresi veya özel dosya içeriği eklemeyin.
