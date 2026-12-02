# Onyear — iOS Yıllık Hedefler Uygulaması

2027'ye girerken ve sonrasında her yıl kullanabileceğin, tamamen iPhone'unda yerel olarak çalışan sade bir yıllık hedefler uygulaması. Başlıktaki **O** halkası, yıl hedeflerin tamamlandıkça dolarak koyulaşır.

## Özellikler

- **Giriş ve sunucu yok:** Hesap oluşturma, giriş ekranı veya internet bağlantısı gerekmez. Tüm hedefler SwiftData ile yalnızca kendi telefonunda saklanır.
- **Her yıl için kullanılabilir:** Aralık ayında otomatik olarak yaklaşan yılı (örn. 2027) açar. Üstteki yıl seçici ile geçmiş veya gelecek herhangi bir yıla (2000–2100) geçebilir, yıllara göre ilerlemeni görebilirsin.
- **İki esnek hedef türü:**
  - **Tek Seferlik:** Tek dokunuşla tamamlandı olarak işaretle.
  - **Sayısal Hedef:** Örn. `12 kitap oku` veya `100 antrenman` — kart üzerindeki `+` / `-` düğmeleriyle anında ilerleme güncelle.
- **Kategoriler ve filtreleme:** Kişisel, Sağlık, Kariyer, Öğrenme, Finans, Seyahat ve Yaratıcılık kategorileri; durum ve kategori filtreleri.
- **Kaydırma kısayolları:** Sağa kaydırarak tamamla/geri al, sola kaydırarak sil veya tamamlanmamış bir hedefi tek hamlede sonraki yıla aktar.
- **JSON yedekleme:** Ayarlar bölümünden hedeflerini JSON dosyası olarak Dosyalar/iCloud Drive'a dışa aktarabilir veya başka bir cihaza içe aktarabilirsin.
- **Türkçe ve İngilizce:** iPhone sistem diline göre otomatik olarak Türkçe veya İngilizce açılır.
- **Açık / Koyu tema:** Sistem temasını takip eder veya Ayarlar'dan manuel seçilebilir.

## Xcode ile iPhone'a Kurulum

1. Klasördeki `YearlyGoals.xcodeproj` dosyasını çift tıklayarak **Xcode** ile aç.
2. Sol panelden **YearlyGoals** projesini → **Targets → YearlyGoals → Signing & Capabilities** sekmesini aç.
3. **Team** bölümünden kendi Apple hesabını (Personal Team ücretsizdir) seç ve gerekirse **Bundle Identifier** değerini kendine özel bir adla değiştir (ör. `com.adiniz.yearlygoals`).
4. iPhone'unu kabloyla Mac'e bağla, üst araç çubuğundan hedef cihaz olarak kendi iPhone'unu seç ve **Run (⌘R)** tuşuna bas.
5. İlk kurulumda iPhone'da **Ayarlar → Genel → VPN ve Aygıt Yönetimi** bölümünden geliştirici profiline güvenmen yeterlidir.

## Simülatörde Çalıştırma ve Testler

Xcode'da üstten bir iPhone simülatörü seçip **⌘R** ile uygulamayı başlatabilir, **⌘U** ile birim testlerini (`YearlyGoalsTests`) çalıştırabilirsin.
