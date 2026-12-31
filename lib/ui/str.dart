import 'dart:ui';

/// Altı dil: Türkçe, İngilizce, Almanca, Fransızca, İspanyolca, Portekizce.
const langs = ['tr', 'en', 'de', 'fr', 'es', 'pt'];
int lang = 1;

void pickLang(Locale l) => lang = langs.contains(l.languageCode) ? langs.indexOf(l.languageCode) : 1;

const _t = <String, List<String>>{
  'level': ['Bölüm', 'Level', 'Level', 'Niveau', 'Nivel', 'Nível'],
  'play': ['Oyna', 'Play', 'Spielen', 'Jouer', 'Jugar', 'Jogar'],
  'daily': ['Günün bulmacası', 'Daily puzzle', 'Tagesrätsel', 'Puzzle du jour', 'Puzle diario', 'Puzzle diário'],
  'dailyDone': ['Bugünkü bulmaca tamam', 'Today is done', 'Heute geschafft', 'Terminé pour aujourd’hui', 'Hoy completado', 'Hoje concluído'],
  'days': ['gün', 'days', 'Tage', 'jours', 'días', 'dias'],
  'streak': ['Seri', 'Streak', 'Serie', 'Série', 'Racha', 'Sequência'],
  'best': ['En iyi', 'Best', 'Rekord', 'Record', 'Mejor', 'Recorde'],
  'themes': ['Temalar', 'Themes', 'Designs', 'Thèmes', 'Temas', 'Temas'],
  'use': ['Kullan', 'Use', 'Nutzen', 'Choisir', 'Usar', 'Usar'],
  'inUse': ['Kullanılıyor', 'In use', 'Aktiv', 'Actif', 'En uso', 'Em uso'],
  'opensAt': ['Bölüm {n}', 'Level {n}', 'Level {n}', 'Niveau {n}', 'Nivel {n}', 'Nível {n}'],
  'settings': ['Ayarlar', 'Settings', 'Einstellungen', 'Réglages', 'Ajustes', 'Ajustes'],
  'sound': ['Ses', 'Sound', 'Ton', 'Son', 'Sonido', 'Som'],
  'vibrate': ['Titreşim', 'Vibration', 'Vibration', 'Vibration', 'Vibración', 'Vibração'],
  'symbols': ['Renklere işaret koy', 'Symbols on colors', 'Symbole auf Farben', 'Symboles sur les couleurs', 'Símbolos en los colores', 'Símbolos nas cores'],
  'noAds': ['Reklamları kaldır', 'Remove ads', 'Werbung entfernen', 'Retirer les pubs', 'Quitar anuncios', 'Remover anúncios'],
  'noAdsOn': ['Reklamlar kaldırıldı', 'Ads removed', 'Werbung entfernt', 'Pubs retirées', 'Anuncios quitados', 'Anúncios removidos'],
  'restore': ['Satın almayı geri yükle', 'Restore purchase', 'Kauf wiederherstellen', 'Restaurer l’achat', 'Restaurar compra', 'Restaurar compra'],
  'privacy': ['Reklam izinleri', 'Ad privacy choices', 'Werbe-Einwilligung', 'Choix de confidentialité', 'Privacidad de anuncios', 'Privacidade dos anúncios'],
  'policy': ['Gizlilik politikası', 'Privacy policy', 'Datenschutz', 'Confidentialité', 'Política de privacidad', 'Política de privacidade'],
  'noBuy': ['Mağazaya ulaşılamadı. Biraz sonra dene.', 'Could not reach the store. Try again soon.', 'Store nicht erreichbar. Später erneut.', 'Boutique injoignable. Réessaie plus tard.', 'No se pudo abrir la tienda. Prueba luego.', 'Loja indisponível. Tente depois.'],
  'noOld': ['Bu hesapta satın alma bulunamadı.', 'No purchase found on this account.', 'Kein Kauf in diesem Konto gefunden.', 'Aucun achat trouvé sur ce compte.', 'No hay compras en esta cuenta.', 'Nenhuma compra nesta conta.'],
  'watch': ['Reklam izle', 'Watch an ad', 'Werbung ansehen', 'Voir une pub', 'Ver un anuncio', 'Ver um anúncio'],
  'again': ['Baştan başla', 'Try again', 'Nochmal', 'Recommencer', 'Reintentar', 'Tentar de novo'],
  'won': ['Bölüm {n} tamam', 'Level {n} complete', 'Level {n} geschafft', 'Niveau {n} terminé', 'Nivel {n} completado', 'Nível {n} concluído'],
  'next': ['Sonraki bölüm', 'Next level', 'Nächstes Level', 'Niveau suivant', 'Siguiente nivel', 'Próximo nível'],
  'ok': ['Tamam', 'OK', 'OK', 'OK', 'OK', 'OK'],
  'chestIn': ['Sandığa {n} bölüm', 'Chest in {n} levels', 'Truhe in {n} Leveln', 'Coffre dans {n} niveaux', 'Cofre en {n} niveles', 'Baú em {n} níveis'],
  'chest': ['Sandık açıldı', 'Chest opened', 'Truhe geöffnet', 'Coffre ouvert', 'Cofre abierto', 'Baú aberto'],
  'double': ['İki katını al', 'Double it', 'Verdoppeln', 'Doubler', 'Duplicar', 'Dobrar'],
  'newTheme': ['Yeni tema açıldı', 'New theme unlocked', 'Neues Design', 'Nouveau thème', 'Nuevo tema', 'Novo tema'],
  'need': ['{t} bitti', 'Out of: {t}', 'Leer: {t}', 'Épuisé : {t}', 'Agotado: {t}', 'Acabou: {t}'],
  'getTwo': ['2 tane al', 'Get 2', '2 holen', 'En obtenir 2', 'Conseguir 2', 'Ganhar 2'],
  'noAd': ['Şu an reklam yok. Biraz sonra dene.', 'No ad right now. Try again soon.', 'Gerade keine Werbung. Später erneut.', 'Pas de pub pour le moment. Réessaie.', 'No hay anuncio ahora. Prueba luego.', 'Sem anúncio agora. Tente depois.'],
  'close': ['Vazgeç', 'Close', 'Schließen', 'Fermer', 'Cerrar', 'Fechar'],
  'album': ['Albüm', 'Album', 'Album', 'Album', 'Álbum', 'Álbum'],
  'magnet': ['Mıknatıs', 'Magnet', 'Magnet', 'Aimant', 'Imán', 'Ímã'],
  'cheer': ['Güzel!,Harika!,Müthiş!,Efsane!', 'Nice!,Great!,Awesome!,Legendary!', 'Schön!,Super!,Klasse!,Legendär!', 'Bien !,Super !,Génial !,Légendaire !', '¡Bien!,¡Genial!,¡Increíble!,¡Leyenda!', 'Boa!,Ótimo!,Incrível!,Lendário!'],
  'teachRock': ['Taş, yanındaki blok toplanınca kırılır', 'Rocks break when a block next to them goes', 'Steine brechen, wenn ein Nachbarblock weg ist', 'La pierre casse si un bloc voisin part', 'La roca se rompe al quitar un bloque vecino', 'A pedra quebra ao tirar um bloco vizinho'],
  'skins': ['Gündüz,Deniz,Gün batımı,Gece,Lavanta', 'Day,Sea,Sunset,Night,Lavender', 'Tag,Meer,Abendrot,Nacht,Lavendel', 'Jour,Mer,Couchant,Nuit,Lavande', 'Día,Mar,Atardecer,Noche,Lavanda', 'Dia,Mar,Pôr do sol,Noite,Lavanda'],
  'hard': ['Paradoks', 'Paradox', 'Paradox', 'Paradoxe', 'Paradoja', 'Paradoxo'],
  'undo': ['Geri al', 'Undo', 'Zurück', 'Annuler', 'Deshacer', 'Desfazer'],
  'move': ['Taşı', 'Move', 'Umstellen', 'Déplacer', 'Mover', 'Mover'],
  'moveHow': ['Bekleyen vagonu boş kenara sürükle', 'Drag a waiting wagon to a free side', 'Zieh einen wartenden Waggon an eine freie Seite', 'Glisse un wagon en attente vers un côté libre', 'Arrastra un vagón en espera a un lado libre', 'Arraste um vagão em espera para um lado livre'],
  'magnetHow': ['Hangi vagon dolsun?', 'Which wagon should fill up?', 'Welcher Waggon soll voll werden?', 'Quel wagon remplir ?', '¿Qué vagón se llena?', 'Qual vagão deve encher?'],
  'waitTurn': ['Önce öndeki vagon çıkmalı', 'The wagon in front goes first', 'Erst der vordere Waggon', 'D’abord le wagon de devant', 'Primero sale el de delante', 'Primeiro sai o da frente'],
  'sideBusy': ['Bu kenar kilitli', 'This side is locked', 'Diese Seite ist gesperrt', 'Ce côté est bloqué', 'Este lado está bloqueado', 'Este lado está bloqueado'],
  'noUndo': ['Geri alınacak hamle yok', 'Nothing to undo', 'Nichts zum Zurücknehmen', 'Rien à annuler', 'Nada que deshacer', 'Nada para desfazer'],
  'noWait': ['Bekleyen vagon ya da boş kenar yok', 'No waiting wagon or free side', 'Kein wartender Waggon oder keine freie Seite', 'Aucun wagon en attente ou côté libre', 'No hay vagón en espera o lado libre', 'Sem vagão em espera ou lado livre'],
  'stuck': ['Kilitlendi', 'Locked up', 'Alles gesperrt', 'Tout est bloqué', 'Todo bloqueado', 'Tudo bloqueado'],
  'cleared': ['Resmin %{n} kadarı temizlendi', '{n}% of the picture cleared', '{n} % des Bildes geschafft', '{n} % de l’image dégagés', '{n} % de la imagen despejado', '{n}% da imagem limpa'],
  'bestOf': ['En iyin: %{n}', 'Your best: {n}%', 'Dein Rekord: {n} %', 'Ton record : {n} %', 'Tu récord: {n} %', 'Seu recorde: {n}%'],
  'newBest': ['Yeni rekorun!', 'New best!', 'Neuer Rekord!', 'Nouveau record !', '¡Nuevo récord!', 'Novo recorde!'],
  'attempt': ['{n}. deneme', 'Attempt {n}', 'Versuch {n}', 'Essai {n}', 'Intento {n}', 'Tentativa {n}'],
  'beaten': ['{n}. denemede aştın!', 'Beaten on attempt {n}!', 'Beim {n}. Versuch geschafft!', 'Réussi à l’essai {n} !', '¡Superado al intento {n}!', 'Superado na tentativa {n}!'],
  'firstTry': ['İlk denemede!', 'First try!', 'Auf Anhieb!', 'Du premier coup !', '¡A la primera!', 'De primeira!'],
  'retry': ['Yeniden dene', 'Try again', 'Noch einmal', 'Réessayer', 'Reintentar', 'Tentar de novo'],
  'getMagnet': ['Mıknatıs kazan', 'Get a magnet', 'Magnet holen', 'Obtenir un aimant', 'Consigue un imán', 'Ganhar um ímã'],
  'chain': ['Zincir!', 'Chain!', 'Kette!', 'Chaîne !', '¡Cadena!', 'Corrente!'],
  'teach1': ['Vagonu bir kenara sürükle', 'Drag the wagon to a side', 'Zieh den Waggon an eine Seite', 'Glisse le wagon vers un côté', 'Arrastra el vagón a un lado', 'Arraste o vagão para um lado'],
  'teach2': ['O kenardan gördüğü kendi rengini toplar', 'It collects its color seen from that side', 'Er sammelt seine Farbe von dieser Seite', 'Il ramasse sa couleur vue de ce côté', 'Recoge su color visto desde ese lado', 'Recolhe a sua cor vista desse lado'],
  'teach3': ['Dolmazsa orada kalır ve kenarı kilitler', 'If not full, it stays and locks the side', 'Nicht voll? Er bleibt und sperrt die Seite', 'Pas plein ? Il reste et bloque le côté', 'Si no se llena, se queda y bloquea el lado', 'Se não encher, fica e bloqueia o lado'],
  'teach4': ['Önü açılınca bekleyen vagon kendi toplar', 'A waiting wagon collects once its view opens', 'Wartende sammeln, sobald der Blick frei ist', 'En attente, il ramasse dès que la vue s’ouvre', 'El que espera recoge al abrirse la vista', 'Quem espera recolhe quando a vista abre'],
  'teach5': ['Dört kenar da kilitlenirse kaybedersin', 'If all four sides lock, you lose', 'Sind alle vier Seiten gesperrt, ist es aus', 'Quatre côtés bloqués et c’est perdu', 'Si se bloquean los cuatro lados, pierdes', 'Se os quatro lados travarem, você perde'],
  'teachHard': ['Paradoks: ilk akla gelen hamle tuzak olabilir', 'Paradox: the obvious move may be a trap', 'Paradox: Der naheliegende Zug kann eine Falle sein', 'Paradoxe : le coup évident peut être un piège', 'Paradoja: la jugada obvia puede ser una trampa', 'Paradoxo: a jogada óbvia pode ser uma armadilha'],
  'teachIce': ['Buz, yazan sayı kadar vagon dolunca erir', 'Ice melts after that many wagons fill up', 'Eis schmilzt nach so vielen vollen Waggons', 'La glace fond après ce nombre de wagons pleins', 'El hielo se derrite tras llenar esos vagones', 'O gelo derrete após encher esses vagões'],
  'teachGate': ['Kapalı kenar, o kadar vagon dolunca açılır', 'A shut side opens after that many wagons fill', 'Die Seite öffnet nach so vielen vollen Waggons', 'Le côté s’ouvre après ce nombre de wagons pleins', 'El lado se abre tras llenar esos vagones', 'O lado abre após encher esses vagões'],
  'sides': ['Alt kenar,Sağ kenar,Üst kenar,Sol kenar', 'Bottom side,Right side,Top side,Left side', 'Untere Seite,Rechte Seite,Obere Seite,Linke Seite', 'Côté bas,Côté droit,Côté haut,Côté gauche', 'Lado inferior,Lado derecho,Lado superior,Lado izquierdo', 'Lado inferior,Lado direito,Lado superior,Lado esquerdo'],
  'colors': ['Siyah,Beyaz,Kırmızı,Turuncu,Sarı,Açık yeşil,Yeşil,Turkuaz,Mavi,Mor,Pembe,Kahverengi,Bej', 'Black,White,Red,Orange,Yellow,Lime,Green,Cyan,Blue,Purple,Pink,Brown,Beige', 'Schwarz,Weiß,Rot,Orange,Gelb,Hellgrün,Grün,Türkis,Blau,Lila,Rosa,Braun,Beige', 'Noir,Blanc,Rouge,Orange,Jaune,Vert clair,Vert,Turquoise,Bleu,Violet,Rose,Marron,Beige', 'Negro,Blanco,Rojo,Naranja,Amarillo,Lima,Verde,Turquesa,Azul,Morado,Rosa,Marrón,Beis', 'Preto,Branco,Vermelho,Laranja,Amarelo,Lima,Verde,Turquesa,Azul,Roxo,Rosa,Marrom,Bege'],
  'back': ['Geri', 'Back', 'Zurück', 'Retour', 'Atrás', 'Voltar'],
  'months': ['Oca,Şub,Mar,Nis,May,Haz,Tem,Ağu,Eyl,Eki,Kas,Ara', 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec', 'Jan,Feb,Mär,Apr,Mai,Jun,Jul,Aug,Sep,Okt,Nov,Dez', 'Janv,Févr,Mars,Avr,Mai,Juin,Juil,Août,Sept,Oct,Nov,Déc', 'Ene,Feb,Mar,Abr,May,Jun,Jul,Ago,Sep,Oct,Nov,Dic', 'Jan,Fev,Mar,Abr,Mai,Jun,Jul,Ago,Set,Out,Nov,Dez'],
  'week': ['Pt,Sa,Ça,Pe,Cu,Ct,Pz', 'Mo,Tu,We,Th,Fr,Sa,Su', 'Mo,Di,Mi,Do,Fr,Sa,So', 'Lu,Ma,Me,Je,Ve,Sa,Di', 'Lu,Ma,Mi,Ju,Vi,Sá,Do', 'Se,Te,Qa,Qi,Sx,Sá,Do'],
};

Iterable<String> get allKeys => _t.keys;
String tr(String k, [Object? n]) {
  var s = _t[k]![lang];
  if (n != null) s = s.replaceAll(RegExp(r'\{[nt]\}'), '$n');
  return s;
}

String skinName(int i) => tr('skins').split(',')[i];
String dayLabel(DateTime d) => '${d.day} ${tr('months').split(',')[d.month - 1]}';

/// Oyun içindeki gizlilik metni (mağaza, politikanın oyunda da bulunmasını ister).
List<String> get policy => lang == 0
    ? const [
        'Oyun hesap istemez. İlerlemen ve ayarların telefonunda durur; Android yedeklemesi açıksa Google hesabının yedeğine de kaydedilebilir. Bunlar bize gönderilmez.',
        'Oyun Google AdMob reklamları gösterir. Google; reklam kimliği, IP adresi (yaklaşık konum), cihaz bilgisi, reklam etkileşimi ve tanılama verilerini reklam göstermek, ölçmek ve sahtekârlığı önlemek için işleyebilir.',
        'Reklam kimliğini Android ayarlarından silebilirsin. Avrupa\'da reklam izinlerini oyunun Ayarlar ekranından değiştirebilirsin.',
        '"Reklamları kaldır" ödemesini Google Play işler. Kart bilgilerin bize ulaşmaz.',
        'Oyun 13 yaşından küçüklere yönelik değildir.',
      ]
    : const [
        'The game needs no account. Progress and settings stay on your phone and, if Android backup is on, may be saved in your Google account backup. They are not sent to us.',
        'The game shows Google AdMob ads. Google may process the advertising ID, IP address (approximate location), device information, ad interactions and diagnostics to serve and measure ads and prevent fraud.',
        'You can delete the advertising ID in Android settings. In Europe you can change your ad choices in the Settings screen of the game.',
        'Google Play processes the "Remove ads" payment. We never receive your card details.',
        'The game is not directed at children under 13.',
      ];
