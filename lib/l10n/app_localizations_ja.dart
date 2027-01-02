// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get navHome => 'ホーム';

  @override
  String get navLibrary => 'ライブラリ';

  @override
  String get navSearch => '検索';

  @override
  String get navProfile => 'プロフィール';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsGeneral => '一般';

  @override
  String get settingsBrowse => 'さがす・観る';

  @override
  String get settingsData => '取り込みとバックアップ';

  @override
  String get back => '戻る';

  @override
  String get save => '保存';

  @override
  String get done => '完了';

  @override
  String get cancel => 'キャンセル';

  @override
  String get close => '閉じる';

  @override
  String get retry => '再試行';

  @override
  String get undo => '元に戻す';

  @override
  String get change => '変更';

  @override
  String get notChosen => '未設定';

  @override
  String get later => 'あとで';

  @override
  String get add => '追加';

  @override
  String get seeSimilar => '似ている世界を見る';

  @override
  String get similarGames => '似ている世界';

  @override
  String get language => '言語';

  @override
  String get languageSystem => 'システム';

  @override
  String get statusPlaying => 'プレイ中';

  @override
  String get statusFinished => 'クリア';

  @override
  String get statusComplete => '100%';

  @override
  String get statusPending => '積みゲー';

  @override
  String get statusAbandoned => '中断';

  @override
  String get pluralPlaying => 'プレイ中';

  @override
  String get pluralFinished => 'クリア済み';

  @override
  String get pluralComplete => '100%';

  @override
  String get pluralPending => '積みゲー';

  @override
  String get pluralAbandoned => '中断';

  @override
  String get lorePlaying => 'セロンを生み出している';

  @override
  String get loreFinished => '空にまたひとつ星';

  @override
  String get loreComplete => '満ちて輝く星';

  @override
  String get lorePending => 'まだ収穫していないセロン';

  @override
  String get loreAbandoned => '消えた世界';

  @override
  String get sortRecent => '最近';

  @override
  String get sortTitle => '名前順';

  @override
  String get sortHours => 'プレイ時間順';

  @override
  String get sortRating => '評価順';

  @override
  String get sortShortest => '短い順';

  @override
  String get rankControlador => 'コントローラー';

  @override
  String get rankViajero => '旅人';

  @override
  String get rankCartografo => '地図師';

  @override
  String get rankArchivista => '記録者';

  @override
  String get rankAstronomo => '天文学者';

  @override
  String get rankHeraldo => '先触れ';

  @override
  String get rankUsurpador => '簒奪者';

  @override
  String get rarityR => 'レア';

  @override
  String get raritySr => 'スーパーレア';

  @override
  String get raritySsr => 'ダブルスーパーレア';

  @override
  String get rarityUl => 'ウルトラ';

  @override
  String get rarityDios => '神';

  @override
  String get rarityCodeDios => '神';

  @override
  String get themeVacio => '虚空';

  @override
  String get themeVacioDesc => 'いつもの空。深い青と静かな星雲。';

  @override
  String get themeNebulosa => '紫の星雲';

  @override
  String get themeNebulosaDesc => 'ツキの後ろに紫の雲が広がる。';

  @override
  String get themeAurora => 'オーロラ';

  @override
  String get themeAuroraDesc => '緑と青の光のカーテンがアソビの上で揺れる。';

  @override
  String get themeEclipse => '日食';

  @override
  String get themeEclipseDesc => '光が消え、ものの縁だけが燃える。';

  @override
  String get genreAccion => 'アクション';

  @override
  String get genreAventura => 'アドベンチャー';

  @override
  String get genreRpg => 'RPG';

  @override
  String get genreMetroidvania => 'メトロイドヴァニア';

  @override
  String get genreSoulslike => 'ソウルライク';

  @override
  String get genrePlataformas => 'プラットフォーマー';

  @override
  String get genreShooter => 'シューター';

  @override
  String get genreTerror => 'ホラー';

  @override
  String get genreRoguelike => 'ローグライク';

  @override
  String get genreEstrategia => 'ストラテジー';

  @override
  String get genrePuzzle => 'パズル';

  @override
  String get genreLucha => '格闘';

  @override
  String get genreCarreras => 'レース';

  @override
  String get genreDeportes => 'スポーツ';

  @override
  String get genreSimulacion => 'シミュレーション';

  @override
  String get genreMundoAbierto => 'オープンワールド';

  @override
  String get genreNarrativo => 'ナラティブ';

  @override
  String get genreSandbox => 'サンドボックス';

  @override
  String get genreIndie => 'インディー';

  @override
  String get genreMultijugador => 'マルチプレイ';

  @override
  String get genreErrantes => '放浪星';

  @override
  String get platformMovil => 'モバイル';

  @override
  String get platformRetro => 'レトロ';

  @override
  String get platformOtra => 'その他';

  @override
  String reqSeron(String amount) {
    return '$amountセロンを集める';
  }

  @override
  String reqStars(int count) {
    return '世界を$countつクリアする';
  }

  @override
  String reqComplete(int count) {
    return '世界を$countつ100%にする';
  }

  @override
  String reqGenre(int count, String genre) {
    return '$genreの世界を$countつクリアする';
  }

  @override
  String reqHours(int count) {
    return 'ライブラリ全体で$count時間プレイする';
  }

  @override
  String reqHoursOne(int count) {
    return '1つの世界で$count時間過ごす';
  }

  @override
  String get travTitleHoursWeek => '長い一週間';

  @override
  String get travTitleHoursMonth => 'コントローラーの一か月';

  @override
  String get travTitleDays => '継続';

  @override
  String get travTitleFinishOne => 'もうひとつの星';

  @override
  String get travTitleFinishMany => '星座づくり';

  @override
  String get travTitleComplete => '満ちる輝き';

  @override
  String travTitleGenre(String genre) {
    return '$genreの空';
  }

  @override
  String get travWhenWeek => '今週';

  @override
  String get travWhenMonth => '今月';

  @override
  String travDescHours(int count, String when) {
    return '$when$count時間プレイする';
  }

  @override
  String travDescDays(int count, String when) {
    return '$when$count日、世界を進める';
  }

  @override
  String travDescFinish(int count, String when) {
    return '$when世界を$countつクリアする';
  }

  @override
  String travDescComplete(int count, String when) {
    return '$when世界を$countつ100%にする';
  }

  @override
  String travDescGenre(String genre, String when) {
    return '$when$genreの世界を1つクリアする';
  }

  @override
  String ledgerWorld(String title) {
    return '$titleがライブラリに加わった';
  }

  @override
  String ledgerHours(String title) {
    return '$titleのプレイ時間';
  }

  @override
  String ledgerStar(String title) {
    return '$titleが星になった';
  }

  @override
  String ledgerWhole(String title) {
    return '$titleが満ちて輝いた';
  }

  @override
  String ledgerTravesia(String title) {
    return '旅路達成:$title';
  }

  @override
  String get ledgerTravesiaAny => '旅路達成';

  @override
  String ledgerSolenStreak(int count) {
    return 'サニーで$count日連続';
  }

  @override
  String ledgerStreak(int count) {
    return 'ツキで$count日連続';
  }

  @override
  String get homeNowPlaying => 'プレイ中';

  @override
  String get solenGathered => '集めたソレン';

  @override
  String get homeNowWatching => '視聴中';

  @override
  String get homeLight => '灯す';

  @override
  String get homeEpisode => '話';

  @override
  String homeSeeAll(int count) {
    return '$count件すべて';
  }

  @override
  String get statHours => '時間';

  @override
  String get homeUnharvested => '未収穫のセロン';

  @override
  String streakActive(int count) {
    return '$count日連続';
  }

  @override
  String get greetingMorning => 'おはようございます';

  @override
  String get greetingAfternoon => 'こんにちは';

  @override
  String get greetingNight => 'こんばんは';

  @override
  String get greetingLateNight => '夜ふかし中';

  @override
  String get greetingEclipseDay => '日食の日';

  @override
  String get greetingEclipseNight => '月食の夜';

  @override
  String get greetingMeteors => '流れ星の夜';

  @override
  String greetingAnniversary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コンステラールで$count年',
    );
    return '$_temp0';
  }

  @override
  String greetingLine(String greeting) {
    return '$greeting、コントローラー';
  }

  @override
  String greetingLineUsurpador(String greeting) {
    return '$greeting、簒奪者';
  }

  @override
  String get seronTrueName => 'セロンの文字で書かれた真の名。誰にも読めない';

  @override
  String get seronGathered => '集めたセロン';

  @override
  String levelShort(int count) {
    return 'Lv.$count';
  }

  @override
  String toNextRank(String amount, String rank) {
    return '$rankまであと$amount';
  }

  @override
  String get firstWorldTitle => '最初の世界を灯そう';

  @override
  String get firstWorldBody => '追加した世界はセロンを生み出し始めます。';

  @override
  String wakeTitle(String title) {
    return '$titleを起こそう';
  }

  @override
  String get wakeOnly => '眠っている世界はこれだけです。';

  @override
  String wakeLongest(int count) {
    return '眠っている$countの世界のうち、いちばん長く待っています。';
  }

  @override
  String get statStars => '星';

  @override
  String get statComplete => '100%';

  @override
  String get searchHere => 'ここで検索';

  @override
  String get librarySearchHint => 'ライブラリを検索';

  @override
  String worldsCount(int count) {
    return '$countの世界';
  }

  @override
  String starsCount(int count) {
    return '$count個の星';
  }

  @override
  String constellationsCount(int count) {
    return '$countつの星座';
  }

  @override
  String darkCount(int count) {
    return '消灯$count';
  }

  @override
  String get filterAll => 'すべて';

  @override
  String get libraryEmptyTitle => '空はまだ暗い';

  @override
  String get libraryEmptyBody => 'プレイ中、クリア済み、積んでいるゲームを追加しよう。どれもアソビの世界です。';

  @override
  String get addFirstGame => '最初の世界を追加';

  @override
  String get noWorldsHere => 'ここに世界はありません';

  @override
  String get gameName => '世界の名前';

  @override
  String get hoursPlayed => 'プレイ時間';

  @override
  String get fieldPlatform => 'プラットフォーム';

  @override
  String get fieldGenres => 'ジャンル';

  @override
  String get searchResults => '検索結果';

  @override
  String get searchTrending => '今年の輝き';

  @override
  String noWorldNamed(String query) {
    return '「$query」という世界はありません';
  }

  @override
  String get searchNotConnected => '検索はまだ接続されていません';

  @override
  String get searchUnreachable => 'アソビに届きませんでした';

  @override
  String get searchNotConnectedBody => 'それまでは手動で世界を追加できます。';

  @override
  String get igdbCredit => 'データ提供:IGDB.com';

  @override
  String get remove => '削除';

  @override
  String removedSnack(String title) {
    return '$titleを削除しました';
  }

  @override
  String get hoursLabel => 'プレイ時間';

  @override
  String get progressLabel => '進行度';

  @override
  String progressAbout(String main) {
    return '約$main中';
  }

  @override
  String get notesLabel => 'メモ';

  @override
  String get notesHint => '感想、どこまで進んだか、残りのこと…';

  @override
  String get controllerOfAsobi => 'アソビのコントローラー';

  @override
  String get usurpadoresTrophies => '簒奪者 · トロフィー';

  @override
  String get usurpadoresTitle => '簒奪者';

  @override
  String get skyOfAsobi => 'アソビの空';

  @override
  String revealedPct(int count) {
    return '$count%判明';
  }

  @override
  String get vitrinaNearest => 'もうすぐ判明';

  @override
  String get skyCardDark => '世界をクリアすると最初の星が灯ります。';

  @override
  String starsInConstellations(String stars, String constellations) {
    return '$constellationsに$stars';
  }

  @override
  String get moreUsurpadores => 'さらなる簒奪者が近づいている';

  @override
  String get skyThemes => '空のテーマ';

  @override
  String get skyThemesBody => 'セロンで解放され、コンステラール全体に反映されます。';

  @override
  String get skyDark => '空はまだ暗い。世界をクリアすると最初の星が灯ります。';

  @override
  String get skyTapHint => '星をタップしてその世界へ';

  @override
  String get skySeeAll => '空全体を見る';

  @override
  String get wanderingStar => '放浪の星';

  @override
  String constellationOf(String genre) {
    return '$genre座';
  }

  @override
  String get darkWorldLine => '消えた世界。クリアすればまた輝きます。';

  @override
  String litOn(String date) {
    return '$dateに点灯';
  }

  @override
  String get visitWorld => 'この世界へ';

  @override
  String seronNeeded(String amount) {
    return '$amount\nセロン';
  }

  @override
  String get unknownUsurpador => '未知の簒奪者';

  @override
  String trophyEarnedOn(String date) {
    return '$dateに獲得したトロフィー';
  }

  @override
  String get trophyToReveal => 'まだ明かされていないトロフィー';

  @override
  String get toRevealIt => '解放の条件';

  @override
  String chaptersWaiting(int count) {
    return '$count章が読まれるのを待っている';
  }

  @override
  String get newUsurpador => '新たな簒奪者';

  @override
  String get somethingCrosses => '何かが空を横切る';

  @override
  String get readStory => '物語を読む';

  @override
  String get travesiasTitle => '旅路';

  @override
  String get travesiasIntro => '毎週、毎月、ツキが道をひらく。歩き切った者がそのセロンを得る。';

  @override
  String get travesiasAllDone => 'すべて達成';

  @override
  String get travesiasToWin => 'これから得られる光';

  @override
  String travesiasDoneOf(int done, int total) {
    return '$total件中$done件達成';
  }

  @override
  String get thisWeek => '今週';

  @override
  String get thisMonth => '今月';

  @override
  String get pastTravesias => '過去の旅路';

  @override
  String get wentOut => '消えた';

  @override
  String get completedLabel => '達成';

  @override
  String get lastDay => '最終日';

  @override
  String daysLeft(int count) {
    return '残り$count日';
  }

  @override
  String travesiaNotice(String title, String amount) {
    return '旅路達成 · $title · +$amountセロン';
  }

  @override
  String get madTitle => 'ラビットホール';

  @override
  String get madFull => 'ラビットホールがいっぱいです。続けるには世界から始め直してください。';

  @override
  String get startHere => 'ここから始める';

  @override
  String get madHint => '世界をタップすると似ている世界が開きます。長押しで移動。';

  @override
  String madSearching(String title) {
    return 'IGDBで$titleを検索中…';
  }

  @override
  String get madFullSunny => 'ラビットホールがいっぱいです。続けるには作品から始め直してください。';

  @override
  String get madHintSunny => '作品をタップすると似ている作品が開きます。長押しで移動。';

  @override
  String madSearchingSunny(String title) {
    return 'TMDBで$titleを検索中…';
  }

  @override
  String get madOfflineBodySunny =>
      'TMDBに接続できませんでした。インターネット接続を確認して、もう一度お試しください。';

  @override
  String get madNotConnectedBodySunny =>
      'コンステラールがTMDBに接続されると、ここに似ている映画やシリーズが表示されます。';

  @override
  String get madNotFoundTitleSunny => 'この作品はTMDBで見つかりません';

  @override
  String get madNotFoundBodySunny => '正確な名前で試すか、検索タブから探してください。';

  @override
  String get madEmptyTitleSunny => '似ている作品はありません';

  @override
  String get madEmptyBodySunny => 'TMDBにはまだ似ている映画やシリーズが登録されていません。';

  @override
  String titlesCount(int count) {
    return '$count作品';
  }

  @override
  String get madLoadingSunny => '似ている作品を検索中…';

  @override
  String get madDeadEndSunny => '似ている作品なし';

  @override
  String get madIdleSunny => 'タップで似ている作品を表示';

  @override
  String get yourTitle => '自分の作品へ';

  @override
  String get seeTitle => '見る・追加';

  @override
  String get madSeeAll => '全体を見る';

  @override
  String get madCenter => '選択中の世界へ移動';

  @override
  String get madOfflineTitle => 'オフライン';

  @override
  String get madOfflineBody => 'IGDBに接続できませんでした。インターネット接続を確認して、もう一度お試しください。';

  @override
  String get madNotConnectedBody => 'コンステラールがIGDBに接続されると、ここに似ている世界が表示されます。';

  @override
  String get madNotFoundTitle => 'この世界はIGDBで見つかりません';

  @override
  String get madNotFoundBody => '正確な名前で試すか、検索タブから探してください。';

  @override
  String get madEmptyTitle => '似ている世界はありません';

  @override
  String get madEmptyBody => 'IGDBにはまだ似ている世界が登録されていません。';

  @override
  String gamesCount(int count) {
    return '$count本';
  }

  @override
  String depthLabel(int count) {
    return '深さ$count';
  }

  @override
  String get madLoading => '似ている世界を検索中…';

  @override
  String madSimilarCount(int count) {
    return '似ている世界$countつ';
  }

  @override
  String get madDeadEnd => '似ている世界なし';

  @override
  String get madError => '読み込み失敗 · タップで再試行';

  @override
  String get madIdle => 'タップで似ている世界を表示';

  @override
  String get yourWorld => '自分の世界へ';

  @override
  String get seeGame => '見る・追加';

  @override
  String get statsTitle => '統計';

  @override
  String get statsSubtitle => '数字で見るあなたの世界';

  @override
  String get statsStarsByMonth => '月ごとの星';

  @override
  String get statsHoursByConstellation => '星座ごとのプレイ時間';

  @override
  String get statsHoursNote => '1つの世界はそのすべてのジャンルに加算されます。';

  @override
  String get statsHoursByGenreA11y => 'ジャンル別プレイ時間';

  @override
  String get statsByStatus => 'ステータス別の世界';

  @override
  String get statsByStatusA11y => 'ステータス別の世界';

  @override
  String get statsPlatforms => 'どこで旅したか';

  @override
  String get statsPlatformsA11y => 'プラットフォーム別の世界';

  @override
  String get statsSeronSources => 'セロンの出どころ';

  @override
  String get statsSeronSourcesA11y => '出どころ別のセロン';

  @override
  String statsWorldsLabel(int count) {
    return '世界';
  }

  @override
  String statsStarsLabel(int count) {
    return '星';
  }

  @override
  String get statsInTotal => '合計';

  @override
  String get statsFinishRate => '始めたうちクリアした割合';

  @override
  String get statsLongest => 'いちばん長い世界';

  @override
  String get statsAverageRating => '平均評価';

  @override
  String get yourSeron => 'あなたのセロン';

  @override
  String get statsNoneInYear => '過去12か月はなし';

  @override
  String statsByMonthA11y(String detail) {
    return '月別、過去12か月。$detail';
  }

  @override
  String get statsOthers => 'その他';

  @override
  String get statsNoPlatform => 'プラットフォームなし';

  @override
  String get seronSourceMundo => '追加した世界';

  @override
  String get seronSourceHoras => 'プレイ時間';

  @override
  String get seronSourceEstrella => '星';

  @override
  String get seronSourceCompleto => '100%';

  @override
  String get seronSourceTravesia => '旅路';

  @override
  String get seronSourceRacha => '連続記録';

  @override
  String get statsCardOpen => '数字で見るあなたの世界';

  @override
  String statsOpensWith(String amount) {
    return '$amountセロンですべて開放';
  }

  @override
  String statsCardGlimpse(String hours, int count) {
    return '$hours · 始めたうち$count%をクリア';
  }

  @override
  String get statsCardLocked => '星座ごとのプレイ時間、月ごとの星、セロンの出どころ。';

  @override
  String get avatarWearing => 'あなたの肖像です';

  @override
  String get avatarUse => 'この顔を肖像にする';

  @override
  String get revealWear => '肖像にする';

  @override
  String get avatarNoFace => 'まだ顔はない。最初に得た簒奪者が顔を貸す。';

  @override
  String avatarSkyWorlds(String month, int count) {
    return '$monthの星座：完遂した世界 $count';
  }

  @override
  String avatarSkySeen(String month, int count) {
    return '$monthの星座：観た作品 $count';
  }

  @override
  String rachaDaysInARow(int count) {
    return '$count日連続';
  }

  @override
  String get rachaTodayCounts => '今日はもう記録済み。明日もう一歩で、火は消えない。';

  @override
  String get rachaRelight => 'どこかの世界の前進か、サニーの下で観た何かが、また灯す。';

  @override
  String get rachaUntilMidnight => '今日はまだ記録なし。真夜中まで間に合う。';

  @override
  String get rachaLore =>
      'コントローラーが世界を進めた日、サニーの下で何かを観た日、光は途切れずに昇る。ツキとサニーは同じ炎を守る。続くほど深く燃える。';

  @override
  String rachaBest(int count) {
    return '最高記録:$count日';
  }

  @override
  String rachaDaysLeft(int count) {
    return 'あと$count日';
  }

  @override
  String get rachaWeek => '直近7日';

  @override
  String get rachaMilestones => '節目';

  @override
  String rachaAtRisk(int count) {
    return '$count日連続:今日はまだ数えられていない';
  }

  @override
  String rachaMilestoneDays(int count) {
    return '$count日';
  }

  @override
  String get rachaSparksTitle => '今日の灯り';

  @override
  String rachaSparkHours(String hours) {
    return '+$hours';
  }

  @override
  String get rachaSparkStar => '星になった';

  @override
  String get rachaSparkFull => '100%';

  @override
  String get rachaSparkSeen => '観た';

  @override
  String get rachaSparkAgain => 'もう一度';

  @override
  String get rachaSparkEpisodes => 'エピソード';

  @override
  String rachaSparksMore(int count) {
    return 'ほか$count件';
  }

  @override
  String rachaDayLit(String day) {
    return '$day:進んだ';
  }

  @override
  String rachaDayDark(String day) {
    return '$day:進みなし';
  }

  @override
  String get rachaKindleTitle => '今日灯すには';

  @override
  String get rachaKindleHour => '+1時間';

  @override
  String toNextLevel(String amount, int count) {
    return 'Lv.$countまであと$amount';
  }

  @override
  String levelUp(int count) {
    return 'Lv.$countに上がった';
  }

  @override
  String get rankUpTitle => '新しいランク';

  @override
  String rankUpFrame(String frame) {
    return 'ランクで「$frame」の枠が解放された。';
  }

  @override
  String get wearFrame => 'つける';

  @override
  String get frameLabel => '枠';

  @override
  String get frameLuz => '光';

  @override
  String get frameOrbita => '軌道';

  @override
  String get frameBrujula => '羅針盤';

  @override
  String get frameArchivo => '書庫';

  @override
  String get frameConstelacion => '星座';

  @override
  String get frameHeraldo => '先触れ';

  @override
  String get frameBrasa => '熾火';

  @override
  String get storyComing => 'その物語はまだ書かれている途中です。';

  @override
  String get seeAll => 'すべて見る';

  @override
  String get seeMore => 'もっと見る';

  @override
  String reqSolen(String amount) {
    return '$amountソレンを集める';
  }

  @override
  String reqSeen(int count) {
    return '映画やドラマを$count本最後まで見る';
  }

  @override
  String reqSeenGenre(int count, String genre) {
    return '$genreの映画やドラマを$count本見る';
  }

  @override
  String reqSeries(int count) {
    return 'ドラマを$count本最後まで見る';
  }

  @override
  String reqWatched(int count) {
    return '映画とドラマを合計$count時間見る';
  }

  @override
  String get vitrinaIntro => '月の者はセロンで、サニーの者はソレンで姿を現す。希少なほど、それ以上のものを求める。';

  @override
  String revealSeeOthers(int count) {
    return '残り$count体をトロフィーで見る';
  }

  @override
  String get cronicaTitle => 'コンステラール年代記';

  @override
  String get cronicaIntro => 'ソラのステンドグラス:レベルが上がるたびに一章が灯る。';

  @override
  String cronicaProgress(int count, int total) {
    return '$total章中$count章が点灯';
  }

  @override
  String cronicaNext(int number, int level, String seron) {
    return '第$number章はLv.$levelで点灯:あと$seron Seron';
  }

  @override
  String tomoLabel(String numeral) {
    return '第$numeral巻';
  }

  @override
  String chapterLabel(int count) {
    return '第$count章';
  }

  @override
  String chapterLocked(int count) {
    return 'Lv.$countで点灯';
  }

  @override
  String storySealed(int number, int level) {
    return 'この者が物語に残したものは、年代記の第$number章がLv.$levelで灯ると読めます。';
  }

  @override
  String storyFromCronica(int number) {
    return '年代記 第$number章';
  }

  @override
  String storySealedPared(int number, int level) {
    return 'サニーでの日々は、白い壁の第$number章が灯る（サニーのLv.$level）と読める。';
  }

  @override
  String storyFromPared(int number) {
    return '白い壁の第$number章';
  }

  @override
  String get claseLabel => 'クラス';

  @override
  String get poderLabel => '力';

  @override
  String get linajeLabel => '血筋';

  @override
  String claseOf(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'nekros': '原初',
      'valthor': '獄炎の騎士',
      'astraeus': '大魔導士',
      'thanatos': '刈り手',
      'celes': '魔術師',
      'aurelia': '暁の聖騎士',
      'lyra': '星の神官',
      'caelum': '吟遊詩人',
      'malakor': '死霊術師',
      'kargoth': '戦の王',
      'ignis_vrak': '巨像',
      'lilith': '魔女',
      'valkan': '堕ちた聖騎士',
      'vaelor': '血の神官',
      'ignis_umbra': '双面の暗殺者',
      'kaelen': '暗殺者',
      'kitsune': '幻術師',
      'vectron': '番人',
      'midas': '探求者',
      'kurogane': '拳の僧',
      'pyros': '妖術師',
      'gorgoroth': '戦の鍛冶師',
      'anselmo': '剛力',
      'ironclad': '守護者',
      'ragnar': '狂戦士',
      'akane': '扇の舞い手',
      'ares_x': '番人',
      'jadkar': '槍使い',
      'kael': '技術魔導士',
      'kaida': 'ドルイド',
      'khora': '細工師',
      'nerida': '海の魔女',
      'ren': '浪人',
      'sora': '神秘家',
      'vanguard': '射手',
      'vespera': '暗殺者',
      'vulkan': '狂戦士',
      'amaya': '守りの巫女',
      'tatsu': '武闘家',
      'afelio': '見つめる者',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String poderName(String poder) {
    String _temp0 = intl.Intl.selectLogic(poder, {
      'cosmico': '宇宙',
      'infernal': '獄炎',
      'necromancia': '死霊術',
      'abismo': '深淵',
      'sangre': '血',
      'sagrado': '聖',
      'sombra': '影',
      'tecnomancia': '技術魔導',
      'naturaleza': '自然',
      'bestial': '獣',
      'ilusion': '幻',
      'forja': '鍛造',
      'memoria': '記憶',
      'jade': '翡翠',
      'inframundo': '冥界',
      'fin': '終焉',
      'reliquia': '形見',
      'trueque': '取引',
      'calcinacion': '焼滅',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String linajeName(String linaje) {
    String _temp0 = intl.Intl.selectLogic(linaje, {
      'humano': '人間',
      'astral': '星の民',
      'cornudo': '角の民',
      'escamado': '鱗の民',
      'driade': '樹の民',
      'bestial': '獣の民',
      'forjado': '鋼の民',
      'draconido': '竜の民',
      'cristalino': '水晶の民',
      'infernal': '獄炎の民',
      'alado': '翼',
      'noMuerto': '不死',
      'sombrio': '影の身',
      'dual': '二身',
      'sangriento': '血の身',
      'oni': '半鬼',
      'chispa': '火花',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get cronicaGoOn => '続きを読む';

  @override
  String get cronicaGoesOn => '物語はここから続く';

  @override
  String get nextChapter => '次の章';

  @override
  String get previousChapter => '前の章';

  @override
  String get levelGiftStar => 'リングに星がひとつ灯った';

  @override
  String get levelGiftChapter => '年代記の章が灯った';

  @override
  String get paredTitle => '白い壁';

  @override
  String get paredIntro => '座って見つめた者たちが語る、サニーの年代記。サニーのレベルが上がるたびに、少しずつ照らされる。';

  @override
  String paredProgress(int count, int total) {
    return '$total章中$count章が点灯';
  }

  @override
  String paredNext(int number, int level, String solen) {
    return '第$number章はサニーのLv.$levelで点灯:あと$solen ソレン';
  }

  @override
  String paredLocked(int count) {
    return 'サニーのLv.$countで点灯';
  }

  @override
  String get paredSit => '座って見る';

  @override
  String get paredGoOn => '続きを見る';

  @override
  String get paredAgain => 'もう一度見る';

  @override
  String get paredLightDown => '明かりを落とす';

  @override
  String get paredLightUp => '明かりを上げる';

  @override
  String get paredToCronica => 'もう半分はツキのステンドグラスで語られる';

  @override
  String get paredReadLast => '「真ん中の石」を読む';

  @override
  String get cronicaToPared => 'もう半分はサニーの白い壁で語られる';

  @override
  String get chapterUnread => '未読';

  @override
  String get levelGiftPared => '白い壁に一章が灯った';

  @override
  String get lazosTitle => '絆';

  @override
  String get lazosIntro => '二人の簒奪者の物語。年代記の外にある。二人とも揃うと開く。';

  @override
  String lazosProgress(int count, int total) {
    return '$totalの絆のうち$countが開いた';
  }

  @override
  String lazoBetween(String a, String b) {
    return '$aと$b';
  }

  @override
  String lazoLockedRarity(String rarity) {
    return '$rarityの簒奪者を獲得すると開く';
  }

  @override
  String get lazoLockedBoth => '二人の簒奪者が揃うと開く';

  @override
  String get lazoAmor => '愛';

  @override
  String get lazoFamilia => '家族';

  @override
  String get lazoRivalidad => '因縁';

  @override
  String get lazoMaestro => '師弟';

  @override
  String get lazoDeuda => '借り';

  @override
  String get lazoPacto => '契約';

  @override
  String get lazosMap => '絆の地図';

  @override
  String get lazosMapTab => '地図';

  @override
  String get lazosMapIntro => '互いにとって誰なのか。一人に触れると、ほかとの繋がりが見える。二人とも揃うと線が灯る。';

  @override
  String get lazosSeeOne => '物語を見る';

  @override
  String get lazoLockedTitle => 'まだ開いていない';

  @override
  String get duelosTitle => '決闘';

  @override
  String get duelosIntro => '向かい合う二人。なぜ戦い、どう終わったのか。決闘では誰も死なない。';

  @override
  String get dueloNoWinner => '勝者なし';

  @override
  String get hermandadesTitle => '仲間たち';

  @override
  String get hermandadesIntro => '自分たちの物語を持つ仲間。全員揃うと開く。';

  @override
  String get lazosMapSunny => 'サニーの者たち';

  @override
  String get lazosMapTsuki => '月の者たち';

  @override
  String get casaTsuki => '月に属する';

  @override
  String get casaSunny => 'サニーに属する';

  @override
  String duelosProgress(int count, int total) {
    return '$totalの決闘のうち$countが揃った';
  }

  @override
  String hermandadesProgress(int count, int total) {
    return '$total組のうち$count組が揃った';
  }

  @override
  String dueloWinner(String name) {
    return '$nameの勝ち';
  }

  @override
  String hermandadMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'あと$count人',
    );
    return '$_temp0';
  }

  @override
  String loreSealed(int number, int level) {
    return '年代記の第$number章がLv.$levelで灯ると読めます。';
  }

  @override
  String get transcendTitle => '超越';

  @override
  String get transcendCardLocked => 'ツキとサニーの両方でLv. 1000 · エーテル界。';

  @override
  String get transcendCardOpen => '両方の世界で最高レベルに到達。超越できる。';

  @override
  String get transcendIntro =>
      'ほとんど誰も辿り着かない。超越するには、ツキとサニーの両方をLv. 1000にしなければならない。何百もの世界を渡り、何千もの世界を観ること。辿り着いた者はエーテル界へ昇り、簒奪者となり、力をどこから得るかを選ぶ。これは本当に打ち込んだ者への贈り物。申請した者には、その姿・クラス・力・血統を持つ自分だけの簒奪者が作られる。';

  @override
  String transcendLocked(int tsuki, int sunny) {
    return 'ツキはLv. $tsuki、サニーはLv. $sunny。両方が1000に達する必要がある。';
  }

  @override
  String get transcendRequest => '変身を申請する';

  @override
  String get transcendCopied => '申請をコピーした。送信すれば、あなたの簒奪者を創る。';

  @override
  String transcendSendTo(String contact) {
    return '$contactに送る';
  }

  @override
  String transcendRequestBody(
    String level,
    String seron,
    String stars,
    String sunnyLevel,
    String solen,
    String source,
    String date,
  ) {
    return '超越申請 · ツキ Lv. $level · $seron セロン · 星$stars · サニー Lv. $sunnyLevel · $solen ソレン · 力：$source · $date';
  }

  @override
  String get transcendReadChapter => '「超越」を読む';

  @override
  String get historyTitle => '履歴';

  @override
  String historyAdded(String status) {
    return 'ライブラリに追加・$status';
  }

  @override
  String get historyArrived => 'ライブラリに追加';

  @override
  String historyStatus(String status) {
    return '$statusに変更';
  }

  @override
  String get timelineSpanUnderDay => '1日未満';

  @override
  String timelineSpanDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count日',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count週間',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countか月',
    );
    return '$_temp0';
  }

  @override
  String timelineSpanYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count年',
    );
    return '$_temp0';
  }

  @override
  String get timelineToday => '今日';

  @override
  String get timelineUnknown => '履歴より前';

  @override
  String timelineSemantics(String spans) {
    return 'タイムライン：$spans';
  }

  @override
  String get historyReview => 'レビューを書いた';

  @override
  String historyShowAll(int count) {
    return 'すべて表示（$count）';
  }

  @override
  String get historyShowLess => '閉じる';

  @override
  String get reviewsTitle => 'レビュー';

  @override
  String get reviewsEmpty => 'この世界のレビューはまだない。';

  @override
  String get writeReview => 'レビューを書く';

  @override
  String get editReview => 'レビューを編集';

  @override
  String get reviewHint => 'どうだった？（任意）';

  @override
  String reviewWhile(String date, String status) {
    return '$date・$status';
  }

  @override
  String get reviewDelete => 'レビューを削除';

  @override
  String get reviewDeleted => 'レビューを削除した';

  @override
  String releaseUpcoming(String date) {
    return '$date発売予定';
  }

  @override
  String get releasesTitle => '発売日';

  @override
  String get releasesBody => '各プラットフォームでの発売日。';

  @override
  String get releaseUnknown => '未定';

  @override
  String get accountTitle => 'アカウント';

  @override
  String get accountPitch => 'ライブラリをクラウドに保存し、どのスマホでも取り戻せる。';

  @override
  String get signInGoogle => 'Googleでログイン';

  @override
  String get signOut => 'ログアウト';

  @override
  String get syncing => 'クラウドに保存中…';

  @override
  String get synced => 'すべてクラウドに保存済み';

  @override
  String get syncFailed => '同期できなかった。タップして再試行。';

  @override
  String get syncNow => '今すぐ同期';

  @override
  String get signInFailed => 'Googleでログインできなかった';

  @override
  String get moreOptions => 'その他';

  @override
  String retireFrom(String status) {
    return '$statusから外す';
  }

  @override
  String get addToBoveda => '保管庫に入れる';

  @override
  String get addToBovedaHint => '時が止まる部屋';

  @override
  String get bovedasTitle => '保管庫';

  @override
  String get bovedasIntro => '保管庫は時が止まる部屋。もう一度眺めたい世界をしまっておこう。';

  @override
  String get bovedasEmpty => 'まだ保管庫がない。';

  @override
  String get bovedaNew => '新しい保管庫';

  @override
  String get bovedaNameHint => '保管庫の名前';

  @override
  String get bovedaCreate => '作成';

  @override
  String get bovedaEmpty => 'この保管庫は空です。「追加」をタップして、しまう世界を選びましょう。';

  @override
  String bovedaWorlds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個の世界',
      zero: '空',
    );
    return '$_temp0';
  }

  @override
  String bovedaTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count作品',
      zero: '空',
    );
    return '$_temp0';
  }

  @override
  String get bovedasIntroSunny => '保管庫は時が止まる部屋。もう一度眺めたい映画やシリーズをしまっておこう。';

  @override
  String get bovedaEmptySunny => 'この保管庫は空です。「追加」をタップして、しまう映画やシリーズを選びましょう。';

  @override
  String get bovedaPickEmpty => 'ライブラリはまだ空です。追加した作品をここにしまえます。';

  @override
  String get bovedaPickNone => 'その名前の作品はライブラリにありません。';

  @override
  String get bovedaWords => '名前と説明';

  @override
  String get bovedaNoteHint => 'どんな保管庫？（任意）';

  @override
  String get bovedaNoteAdd => '説明を追加';

  @override
  String get bovedaCoverChoose => 'カバーを選ぶ';

  @override
  String get bovedaCoverFirst => 'いつも先頭の作品';

  @override
  String get bovedaOrder => '並べ替え';

  @override
  String get bovedaOrderHint => 'ハンドルをドラッグ。新しくしまった作品は一番上に入ります。';

  @override
  String get skySeeInLibrary => 'ライブラリで見る';

  @override
  String get bovedaDeleteBodySunny => '中の作品はライブラリに残ります。';

  @override
  String get bovedaDelete => '保管庫を削除';

  @override
  String bovedaDeleteTitle(String name) {
    return '$nameを削除しますか?';
  }

  @override
  String get bovedaDeleteBody => '世界はライブラリに残ります。';

  @override
  String bovedaDeleted(String name) {
    return '$nameを削除した';
  }

  @override
  String get bovedasOpen => 'あなたの保管庫';

  @override
  String get bovedasPublicTitle => '公開保管庫';

  @override
  String get bovedasPublicIntro => '他のコントローラーが開けておいた保管庫。中をのぞいてみよう。';

  @override
  String get bovedasPublicEmpty => 'まだ公開保管庫がない。';

  @override
  String get bovedasPublicError => '読み込めなかった。タップして再試行。';

  @override
  String get bovedasExplore => '公開保管庫を見る';

  @override
  String get bovedasExploreHint => '他のコントローラーの保管庫';

  @override
  String get bovedaPublic => '公開';

  @override
  String get bovedaPrivate => '非公開';

  @override
  String get bovedaMakePrivate => '非公開にする';

  @override
  String get bovedaMakePublic => '公開する';

  @override
  String get bovedaPublicHint => '誰でも見られる';

  @override
  String get bovedaPrivateHint => '自分だけが見られる';

  @override
  String get bovedasPublicNote => '新しい保管庫は非公開で、自分だけが見られる。⋯メニューから公開できる。';

  @override
  String get bovedaNeedsAccount =>
      '公開保管庫を他の人に見せるには、プロフィール → 設定 → アカウントでGoogleにログインしよう。';

  @override
  String bovedaBy(String name) {
    return '$nameの保管庫';
  }

  @override
  String get someController => 'あるコントローラー';

  @override
  String get ambienteTsuki => 'ツキ';

  @override
  String get ambienteSunny => 'サニー';

  @override
  String get ambienteTsukiHint => 'ゲーム';

  @override
  String get ambienteSunnyHint => '映画とシリーズ';

  @override
  String get ambienteNews => '新着あり';

  @override
  String get sunnyTitle => 'サニー';

  @override
  String get sunnyEpithet => '始まりの星';

  @override
  String get sunnyWakingBody => 'ここに映画とシリーズが集まる。探され、観たと記され、太陽を灯す。';

  @override
  String get signingIn => 'Googleを開いています…';

  @override
  String get celestialCredits => '月：NASA科学可視化スタジオ。太陽：NASA/SDOとAIA科学チームの提供。';

  @override
  String get manchaHere => 'ここに住む者';

  @override
  String get manchaName => 'ラ・マンチャ';

  @override
  String get manchaLoreLight =>
      'サニーの顔には、光の戻らない場所がある。ラ・マンチャである。サニーで燃えるものはみな、遅かれ早かれその近くを通り、そこに落ちたものは消える。けれど、何ものもなくなりはしない。変わるのだ。ラ・マンチャで死んだ光は、その底まで下りて、熾火になる。';

  @override
  String get manchaLoreDweller =>
      'そこに、アフェリオが住んでいる。まるごと見た者はいない。見えるのは息だけだ。いちばん深いところで、灯っては消える赤い熾火。セレスは月蝕、アフェリオは日蝕。ツキがサニーを覆う日、ふたりは同時に目を開けるのだという。';

  @override
  String get manchaWake => '目覚めさせるには';

  @override
  String get manchaVisit => 'アフェリオのところへ';

  @override
  String get manchaSemantics => 'ラ・マンチャ、サニーの死の領域';

  @override
  String cicloLabel(String numeral) {
    return 'サイクル $numeral';
  }

  @override
  String get cicloFotosfera => '光球';

  @override
  String get cicloCromosfera => '彩層';

  @override
  String get cicloCorona => 'コロナ';

  @override
  String get cicloFotosferaBody => 'アソビの目に映る太陽：沸き立つ粒状斑と、その顔にあるラ・マンチャ。';

  @override
  String get cicloCromosferaBody => 'NASAが304Åで見たプラズマの肌：赤く、生きていて、落ち着かない。';

  @override
  String get cicloCoronaBody => 'NASAが171Åで見たコロナ：磁場に結ばれた黄金のプラズマのループ。';

  @override
  String cicloOpensAt(int level) {
    return 'レベル$levelで開放';
  }

  @override
  String cicloLevel(int level) {
    return 'Lv.$level';
  }

  @override
  String cicloNext(String numeral, int level, String seron) {
    return 'サイクル $numeral はサニー Lv.$level · あと$seronソレン';
  }

  @override
  String get cicloSection => 'サニーの太陽';

  @override
  String get cicloNewTitle => 'サニーが新しいサイクルに入った';

  @override
  String get cicloNewSee => '見る';

  @override
  String get cicloNewLater => 'あとで';

  @override
  String get cicloPeek => '予告：このサイクルはこう燃える。レベルが上がると空に来る。';

  @override
  String get movieName => '映画またはシリーズ';

  @override
  String movieNoMatch(String query) {
    return '「$query」は見つかりません';
  }

  @override
  String get movieTrending => '今週の話題';

  @override
  String get movieSearchUnreachable => 'サニーに届きませんでした';

  @override
  String get movieSearchNotConnectedBody => 'それまでは映画やシリーズを手動で追加できます。';

  @override
  String get movieShelfSeeAll => 'すべて見る';

  @override
  String get movieViewShelves => '状態ごとに見る';

  @override
  String get movieViewGrid => 'まとめて見る';

  @override
  String get movieShelfPorVer => '見たい';

  @override
  String get movieShelfViendo => '視聴中';

  @override
  String get movieShelfVistas => '視聴済み';

  @override
  String get movieShelfAbandonadas => '中断';

  @override
  String get movieStatusPorVer => '見たい';

  @override
  String get movieStatusVista => '見た';

  @override
  String get movieStatusAbandonada => '途中でやめた';

  @override
  String get movieMarkSeen => '見た';

  @override
  String get movieOpen => '詳細を見る';

  @override
  String get movieInLibrary => 'あなたの映画館に';

  @override
  String movieDirectedBy(String names) {
    return '監督：$names';
  }

  @override
  String movieRuntimeShort(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String movieHoursShort(int hours) {
    return '$hours時間';
  }

  @override
  String movieMinutesShort(int minutes) {
    return '$minutes分';
  }

  @override
  String movieSeasonsShort(int count) {
    return '$countシーズン';
  }

  @override
  String movieHoursMinutes(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String movieMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String get movieImdbOpen => 'IMDbで見る';

  @override
  String movieImdbVotes(String votes) {
    return '$votes票';
  }

  @override
  String get movieRecommended => 'こちらもおすすめ';

  @override
  String get movieSagaHere => 'この作品';

  @override
  String movieSagaPhase(int number) {
    return 'フェーズ$number';
  }

  @override
  String movieSagaSeen(int seen, int total) {
    return '$total本中$seen本を鑑賞';
  }

  @override
  String get movieCast => 'キャスト';

  @override
  String get movieViewings => '鑑賞記録';

  @override
  String get movieSeenAgain => 'もう一度見た';

  @override
  String movieViewingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count回見た',
      zero: 'まだ見ていない',
    );
    return '$_temp0';
  }

  @override
  String get homeLayoutTitle => 'ホームのカスタマイズ';

  @override
  String get homeLayoutHint => 'ドラッグで並べ替え、見たくないものはオフに。ツキとサニーで別々に設定できます。';

  @override
  String get homeLayoutBody => '表示するカードと順番';

  @override
  String get homeLayoutReset => 'リセット';

  @override
  String get homeCardWorlds => 'ワールドの概要';

  @override
  String get homeCardCine => 'シネマの概要';

  @override
  String get homeCardLiked => 'お気に入りに似た作品';

  @override
  String get homeCardGlanceBody => '数字と今週';

  @override
  String get homeCardYearBody => '12月と1月に表示';

  @override
  String get homeCardWeekBody => '日曜日に表示';

  @override
  String get homeCardMemoryBody => 'この日の思い出があるときに表示';

  @override
  String get capsuleTitle => 'タイムカプセル';

  @override
  String get capsuleInvite => '期待していることを書きましょう。最後までたどり着くと開きます。';

  @override
  String get capsuleSealed => 'カプセルは封印中';

  @override
  String capsuleSealedBody(String date) {
    return '$dateに封印。最後までたどり着くと開きます。';
  }

  @override
  String get capsuleOpened => '期待していたこと';

  @override
  String capsuleWritten(String date) {
    return '$dateに書きました';
  }

  @override
  String get capsuleHint => '何を期待していますか？始めたい理由は？';

  @override
  String get capsuleSeal => '封印する';

  @override
  String get capsuleDelete => 'カプセルを削除';

  @override
  String get capsuleDeleted => 'カプセルを削除しました';

  @override
  String capsuleOpenedNotice(String title) {
    return '「$title」のカプセルが開きました';
  }

  @override
  String get capsuleRead => '読む';

  @override
  String get caminoTitle => 'あなたの道のり';

  @override
  String get caminoInvite => '今いる場所を記録しよう。立ち寄るたびに星がひとつ灯ります';

  @override
  String caminoOf(int n, int total) {
    return '$total中$n';
  }

  @override
  String caminoStops(int n) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '$nか所');
    return '$_temp0';
  }

  @override
  String caminoStop(int n) {
    return '$n番目の場所';
  }

  @override
  String get caminoHere => '現在地';

  @override
  String get caminoHereNow => 'いまここ';

  @override
  String caminoAt(String stop) {
    return '現在地：$stop';
  }

  @override
  String get caminoWhole => '道のり制覇';

  @override
  String get caminoNext => '次に着いた';

  @override
  String get caminoEnd => 'クリアした';

  @override
  String get caminoEndBody => '星座がすべて灯ります';

  @override
  String get caminoWhere => '今どこにいますか？';

  @override
  String get caminoArrived => 'どこに着きましたか？';

  @override
  String get caminoHowFar => 'どこまで進みましたか？';

  @override
  String caminoStay(String stop) {
    return 'まだ$stop';
  }

  @override
  String get caminoStayBody => '前と同じ場所';

  @override
  String get caminoNextStop => '次の場所に着いた';

  @override
  String get caminoNextBody => '星がもうひとつ灯ります';

  @override
  String get caminoFurther => 'もっと先';

  @override
  String get caminoFurtherBody => '道のりから選ぶ';

  @override
  String get caminoNameHint => '章・ミッション・場所';

  @override
  String get caminoNoteHint => '次に何をするところでしたか？（任意）';

  @override
  String get caminoNumber => '何番目';

  @override
  String get caminoTotal => '全部でいくつ';

  @override
  String get caminoUnknown => '不明';

  @override
  String caminoReached(String stop) {
    return '$stopに到着しました';
  }

  @override
  String get caminoRemove => 'この場所を削除';

  @override
  String get caminoRemoved => '場所を削除しました';

  @override
  String get caminoClear => '道のりを削除';

  @override
  String get caminoCleared => '道のりを削除しました';

  @override
  String get caminoTap => '着いたらタップ';

  @override
  String caminoMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ほか$nか所',
    );
    return '$_temp0';
  }

  @override
  String get caminoLast => '終点';

  @override
  String get caminoDone => '進行度';

  @override
  String get caminoPlayed => 'プレイ時間';

  @override
  String get caminoPace => 'あなたのペースで';

  @override
  String get memoryTitle => '今日と同じ日';

  @override
  String memoryYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years年前',
    );
    return '$_temp0';
  }

  @override
  String memoryFinished(String title) {
    return '$titleをクリアしました';
  }

  @override
  String memorySeen(String title) {
    return '$titleを観ました';
  }

  @override
  String get homeCardMetasBody => '今年の目標の進み具合';

  @override
  String get homeCardTravesiasBody => '非表示でも進みます';

  @override
  String get homeCardSleepingBody => 'いちばん長く待っている作品';

  @override
  String get homeCardLikedBody => 'まだ持っていないワールド';

  @override
  String get searchOutside => 'カタログ全体から探す';

  @override
  String get nothingHere => 'ここには何もありません';

  @override
  String get bovedasPublicFirst => '最初の一つを公開しましょう。自分の保管庫の⋯メニューからできます。';

  @override
  String get travesiasEmpty => '何か保存すると旅路が開きます。';

  @override
  String statsUnlockTitle(String amount) {
    return '$amountセロンで開放';
  }

  @override
  String statsUnlockLeft(String amount, String hours) {
    return 'あと$amountセロン（プレイ約$hours）';
  }

  @override
  String get moodAsk => '今の気分は？';

  @override
  String get moodShort => '短め';

  @override
  String get moodLight => '軽め';

  @override
  String get moodTears => '泣ける';

  @override
  String get moodTense => 'ハラハラ';

  @override
  String get moodFriends => 'みんなで';

  @override
  String get moodElsewhere => '別世界へ';

  @override
  String get metasTitle => '目標';

  @override
  String metasOf(String year) {
    return '$year年の目標';
  }

  @override
  String get metasIntro => 'この一年でやりたいこと。記録した分だけ、自動で進みます。';

  @override
  String get metaMundos => 'クリアした世界';

  @override
  String get metaHoras => 'プレイ時間';

  @override
  String get metaPeliculas => '見た映画';

  @override
  String get metaSeries => '見終えたシリーズ';

  @override
  String get metaHorasSunny => '映画とシリーズの時間';

  @override
  String get metaNone => '目標なし';

  @override
  String get metaSet => '目標を決める';

  @override
  String get metaRemove => '目標を消す';

  @override
  String get metaLess => '減らす';

  @override
  String get metaMore => '増やす';

  @override
  String metaProgress(String value, String target) {
    return '$value / $target';
  }

  @override
  String get metaDone => '目標達成';

  @override
  String metaDoneNotice(String goal, String target) {
    return '目標達成 · $goal: $target';
  }

  @override
  String get metaStarts => '1月1日から';

  @override
  String get metaEnded => 'ここまで進みました';

  @override
  String get metaOnPace => '順調';

  @override
  String metaPaceBoth(String pace, String rate) {
    return '$pace · $rate';
  }

  @override
  String metaToGetThere(String rate) {
    return '達成まで: $rate';
  }

  @override
  String metaPerDay(String count) {
    return '1日に$count';
  }

  @override
  String metaPerWeek(String count) {
    return '週に$count';
  }

  @override
  String metaPerMonth(String count) {
    return '月に$count';
  }

  @override
  String metaLeft(int count) {
    return 'あと$count';
  }

  @override
  String metaHoursLeft(String count) {
    return 'あと$count';
  }

  @override
  String metaEveryMonths(String count, int months) {
    return '$monthsか月に$count';
  }

  @override
  String metaThatYear(String year, String count) {
    return '$year年: $count';
  }

  @override
  String metasAsk(String year) {
    return '$year年は何を達成したい？';
  }

  @override
  String get metasAskBody => '世界や時間の目標を決めて、進みを見守ろう。';

  @override
  String get metasAskBodySunny => '映画、シリーズ、時間の目標を決めて、進みを見守ろう。';

  @override
  String metasEmpty(String year) {
    return '$year年の目標を決める';
  }

  @override
  String get movieRemoveViewing => 'この記録を消す';

  @override
  String get movieViewingRemoved => '記録を消しました';

  @override
  String get movieWantAgain => 'もう一度見たい';

  @override
  String get movieAgain => 'もう一度見たい作品';

  @override
  String get movieViewingNoteAdd => 'コメントを追加';

  @override
  String get movieViewingNoteHint => '今回はどうだった？';

  @override
  String get tonightAgain => 'もう一度見たい作品';

  @override
  String get movieYourRating => 'あなたの評価';

  @override
  String get movieReview => 'あなたのレビュー';

  @override
  String get movieWriteReview => 'レビューを書く';

  @override
  String get movieReviewHint => '何が心に残った？';

  @override
  String get movieSave => '保存';

  @override
  String movieDeleted(String title) {
    return '「$title」を外しました';
  }

  @override
  String get movieUndo => '元に戻す';

  @override
  String get movieLibraryEmpty => '映画館はまだ空っぽ';

  @override
  String get movieLibraryEmptyBody => '映画やシリーズを探して「見た」「視聴中」「見たい」にしよう。';

  @override
  String get movieGoSearch => '映画とシリーズを探す';

  @override
  String get movieFilterAll => 'すべて';

  @override
  String get movieSortRecent => '最近';

  @override
  String get movieSortTitle => 'タイトル';

  @override
  String get movieSortYear => '年';

  @override
  String get movieSortRating => '評価が高い順';

  @override
  String get movieStatSeen => '本見た';

  @override
  String get movieStatToSee => '本見たい';

  @override
  String get movieStatHours => '時間';

  @override
  String get movieSearchLibrary => '映画館を検索';

  @override
  String get movieNoneShown => 'この条件のものはありません';

  @override
  String get movieGone => 'もう映画館にありません';

  @override
  String get posterPeek => '場面を見る';

  @override
  String get posterUnpeek => '表紙に戻る';

  @override
  String movieTopGenre(String genre) {
    return '好きなジャンル：$genre';
  }

  @override
  String get movieCredits =>
      '映画・シリーズのデータ：TMDB。本製品はTMDB APIを使用していますが、TMDBによる承認・認定を受けたものではありません（This product uses the TMDB API but is not endorsed or certified by TMDB）。評価：IMDb（imdb.comの許可を得て使用）。配信情報：JustWatch。';

  @override
  String get movieGenreAccion => 'アクション';

  @override
  String get movieGenreAventura => 'アドベンチャー';

  @override
  String get movieGenreAnimacion => 'アニメーション';

  @override
  String get movieGenreComedia => 'コメディ';

  @override
  String get movieGenreCrimen => '犯罪';

  @override
  String get movieGenreDocumental => 'ドキュメンタリー';

  @override
  String get movieGenreDrama => 'ドラマ';

  @override
  String get movieGenreFamilia => 'ファミリー';

  @override
  String get movieGenreFantasia => 'ファンタジー';

  @override
  String get movieGenreHistoria => '歴史';

  @override
  String get movieGenreTerror => 'ホラー';

  @override
  String get movieGenreMusica => '音楽';

  @override
  String get movieGenreMisterio => 'ミステリー';

  @override
  String get movieGenreRomance => 'ロマンス';

  @override
  String get movieGenreCienciaFiccion => 'SF';

  @override
  String get movieGenreSuspenso => 'スリラー';

  @override
  String get movieGenreBelica => '戦争';

  @override
  String get movieGenreWestern => '西部劇';

  @override
  String get movieGenreTelefilme => 'テレビ映画';

  @override
  String get movieWhereToWatch => '配信・レンタル';

  @override
  String get movieWatchStream => '定額見放題';

  @override
  String get movieWatchFree => '無料';

  @override
  String get movieWatchRent => 'レンタル';

  @override
  String get movieWatchBuy => '購入';

  @override
  String get movieWatchCredit => '配信情報：JustWatch';

  @override
  String get movieWatchOpen => '選択肢を見る';

  @override
  String homeTonightFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'これから見る$count件からサニーが選びます',
    );
    return '$_temp0';
  }

  @override
  String get movieTonight => '今日は何を見る？';

  @override
  String get movieTonightPick => 'サニーのおすすめ';

  @override
  String get movieTonightGo => 'これにする';

  @override
  String get movieTonightAnother => '別のを';

  @override
  String ledgerSolenObra(String title) {
    return '$titleがサニーに入った';
  }

  @override
  String ledgerSolenVista(String title) {
    return '$titleを観た';
  }

  @override
  String ledgerSolenRevista(String title) {
    return '$titleをもう一度観た';
  }

  @override
  String ledgerSolenResena(String title) {
    return '$titleをレビューした';
  }

  @override
  String ledgerSolenEpisodios(String title) {
    return '$titleのエピソード';
  }

  @override
  String get solenSourceObra => 'ライブラリ';

  @override
  String get solenSourceVista => '視聴';

  @override
  String get solenSourceRevista => '再視聴';

  @override
  String get solenSourceResena => 'レビュー';

  @override
  String get solenSourceEpisodios => 'エピソード';

  @override
  String get movieStatusViendo => '視聴中';

  @override
  String get movieStatusTerminada => '完走';

  @override
  String get movieKindAll => 'すべて';

  @override
  String get movieKindMovies => '映画';

  @override
  String get movieKindSeries => 'シリーズ';

  @override
  String get movieSeriesBadge => 'シリーズ';

  @override
  String get movieMovieBadge => '映画';

  @override
  String movieSeasons(int count) {
    return '$countシーズン';
  }

  @override
  String movieEpisodes(int count) {
    return '$count話';
  }

  @override
  String movieEpisodesSeen(int seen, int total) {
    return '$total話中$seen話';
  }

  @override
  String movieEpisodesSeenOpen(int seen) {
    return '$seen話視聴';
  }

  @override
  String get movieEpisodeNext => '+1話';

  @override
  String get movieEpisodeBack => '1話戻す';

  @override
  String get movieEpisodesTitle => 'エピソード';

  @override
  String get movieEpisodesSet => '何話まで観た？';

  @override
  String movieCreatedBy(String names) {
    return '制作：$names';
  }

  @override
  String get solenName => 'ソレン';

  @override
  String solenLevelLine(int level, String solen) {
    return 'Lv. $level · $solen ソレン';
  }

  @override
  String solenToNext(String count, int level) {
    return 'Lv. $levelまで$countソレン';
  }

  @override
  String solenLevelUp(int level) {
    return 'サニーがLv. $levelに到達';
  }

  @override
  String get transcendChoose => '力をどこから得る？';

  @override
  String get transcendChooseTsuki => 'ツキから奪う';

  @override
  String get transcendChooseTsukiBody => '月へ降り、そこに眠るセロンを奪う。昔からの簒奪者のように。';

  @override
  String get transcendChooseSunny => 'サニーを周回する';

  @override
  String get transcendChooseSunnyBody =>
      'サニーからは奪えない。その炎は燃やさず、分解する。近くに浮かぶ土の球「トゥムルト」から、その力を周回することしかできない。';

  @override
  String get transcendMaxReached => 'ツキとサニーの両方で最高レベルに到達';

  @override
  String get cineStatsTitle => '数字で見るシネマ';

  @override
  String get cineStatsOpen => '統計を見る';

  @override
  String cineStatsMovies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本の映画',
    );
    return '$_temp0';
  }

  @override
  String cineStatsSeries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本のシリーズ完走',
    );
    return '$_temp0';
  }

  @override
  String cineStatsEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '話のエピソード',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsHours => 'スクリーンの前で';

  @override
  String cineStatsDays(int count) {
    return 'まる$count日分の映画';
  }

  @override
  String cineStatsAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '回の見返し',
    );
    return '$_temp0';
  }

  @override
  String get cineStatsByMonth => '月ごとの視聴';

  @override
  String cineStatsViewings(int count) {
    return '$count回視聴';
  }

  @override
  String get cineStatsGenres => 'ジャンル別の時間';

  @override
  String get cineStatsGenresNote => '作品はそれぞれのジャンルに数えられます。';

  @override
  String get cineStatsDirectors => 'いちばん物語を語ってくれた人';

  @override
  String get cineStatsDirectorsA11y => '監督別の視聴作品';

  @override
  String get cineStatsDecades => '年代別';

  @override
  String get cineStatsDecadesA11y => '年代別の視聴作品';

  @override
  String cineStatsDecade(String decade) {
    return '$decade年代';
  }

  @override
  String get cineStatsByStatus => '状態別のシネマ';

  @override
  String get cineStatsByStatusA11y => '状態別の作品';

  @override
  String get cineStatsSolen => 'ソレンの出どころ';

  @override
  String get cineStatsSolenA11y => '出どころ別のソレン';

  @override
  String get cineStatsFavorite => 'お気に入り';

  @override
  String get cineStatsLongest => '観たなかで一番長い作品';

  @override
  String get cineStatsEmpty => 'まだ数えるものがありません';

  @override
  String get cineStatsEmptyBody => '映画を観た印をつけるか、シリーズのエピソードを進めると、ここに数字が現れます。';

  @override
  String movieEpisodeRuntime(int minutes) {
    return '1話$minutes分';
  }

  @override
  String get lightLedger => '光の出どころ';

  @override
  String get accountDelete => 'アカウントを削除';

  @override
  String get accountDeleteTitle => 'アカウントを削除しますか？';

  @override
  String get accountDeleteBody =>
      'クラウド上のコピー（ゲーム、映画とシリーズ、セロン、ソレン、簒奪者、保管庫、旅路、レビュー）と、アカウント自体が完全に削除されます。確認のため、Googleでもう一度アカウントを選んでください。元に戻せません。';

  @override
  String get accountDeleteClearPhone => 'この端末に保存したデータも削除する';

  @override
  String get accountDeleteClearPhoneOn => 'アプリはインストール直後のように空になります。';

  @override
  String get accountDeleteClearPhoneOff => 'この端末のデータは残り、アカウントなしで使い続けられます。';

  @override
  String get accountDeleteConfirm => '完全に削除';

  @override
  String get accountDeleting => 'アカウントを削除中…';

  @override
  String get accountDeleted => 'アカウントを削除しました。';

  @override
  String get accountDeleteFailed => 'アカウントを削除できませんでした。接続を確認してもう一度お試しください。';

  @override
  String get accountDeleteMismatch =>
      'ログインしたのと同じGoogleアカウントを選んでください。何も削除されていません。';

  @override
  String get navHoldToSwitch => '長押しでツキとサニーを切り替え';

  @override
  String get navProfileNew => '新しいお知らせがあります';

  @override
  String get navLibraryNew => '待っていた作品が出ました';

  @override
  String get estrenosTitle => '新着';

  @override
  String get calendarTitle => 'これからの公開';

  @override
  String get calendarToday => '今日';

  @override
  String get calendarTomorrow => '明日';

  @override
  String calendarInDays(int n) {
    return 'あと$n日';
  }

  @override
  String get calendarWeek => '7日以内';

  @override
  String calendarSometime(int year) {
    return '$year年中';
  }

  @override
  String releaseQuarter(String quarter, int year) {
    String _temp0 = intl.Intl.selectLogic(quarter, {
      'q1': '1',
      'q2': '2',
      'q3': '3',
      'other': '4',
    });
    return '$year年第$_temp0四半期';
  }

  @override
  String get calendarGame => 'ゲーム';

  @override
  String get calendarFilm => '映画';

  @override
  String get calendarEpisode => '新しいエピソード';

  @override
  String get calendarEmpty => '日付が決まっているものはありません';

  @override
  String get calendarEmptyBody => '積んでいるゲーム、見たい映画、追っているシリーズの日付が決まると、ここに並びます。';

  @override
  String get shortcutContinue => '続きをプレイ';

  @override
  String shortcutContinueWith(String title) {
    return '「$title」の続き';
  }

  @override
  String estrenoGameOut(String date) {
    return '発売済み・$date';
  }

  @override
  String estrenoEpisode(int season, int episode, String date) {
    return '新エピソード・S$season E$episode・$date';
  }

  @override
  String estrenoEpisodeDate(String date) {
    return '新エピソード・$date';
  }

  @override
  String estrenoComing(String date) {
    return '$date発売';
  }

  @override
  String estrenoNextEpisode(String date) {
    return '次のエピソード：$date';
  }

  @override
  String get avisosTitle => 'スマホへの通知';

  @override
  String get avisosBody => '発売、新エピソード、途切れそうな連続記録、まもなく終わる旅路をお知らせします。';

  @override
  String get avisosDenied => 'スマホの設定でConstelarの通知をオンにしてください。';

  @override
  String get avisosSection => '通知';

  @override
  String get avisoRachaChannel => '連続記録';

  @override
  String get avisoRachaChannelBody => '連続記録が途切れそうなとき';

  @override
  String avisoRachaTitle(int count) {
    return '$count日連続の灯りが今夜消えます';
  }

  @override
  String get avisoRachaBody => '真夜中までに、世界での一歩か、サニーで観た何かがあれば、灯りは続く。';

  @override
  String avisoRachaBestTitle(int count) {
    return '最長記録の$count日連続が今夜消えます';
  }

  @override
  String avisoRachaMilestoneTitle(int milestone) {
    return '$milestone日まであと1日。灯りを消さないで';
  }

  @override
  String avisoRachaLastTitle(int count) {
    return '$count日連続の灯り、残り1時間';
  }

  @override
  String avisoRachaBodyBoth(String world, String series) {
    return '$worldで1時間、または$seriesを1話。それだけで真夜中まで灯りは続く。';
  }

  @override
  String avisoRachaBodyWorld(String world) {
    return '$worldで1時間。それだけで真夜中まで灯りは続く。';
  }

  @override
  String avisoRachaBodySeries(String series) {
    return '$seriesを1話。それだけで真夜中まで灯りは続く。';
  }

  @override
  String get avisoRachaActionHour => '1時間を追加';

  @override
  String get avisoRachaActionEpisode => 'もう1話';

  @override
  String get avisoTravesiaChannelBody => 'もうすぐ終わる旅路があと少しのとき';

  @override
  String avisoTravesiaTitle(String travesia) {
    return '$travesiaは今日まで';
  }

  @override
  String avisoTravesiaBody(int progress, int target, String goal) {
    return '$targetのうち$progressまで達成：$goal';
  }

  @override
  String get avisoChannel => '新作';

  @override
  String get avisoChannelBody => '待っている世界とシリーズの新エピソード';

  @override
  String avisoGameTitle(String title) {
    return '$titleが発売されました';
  }

  @override
  String get avisoGameBody => '待っていた世界に入れるようになりました。';

  @override
  String avisoEpisodeTitle(String title) {
    return '$titleの新エピソード';
  }

  @override
  String get avisoEpisodeBody => '配信が始まりました。見終わったらConstelarで記録しましょう。';

  @override
  String get movieHoldToAdd => '長押しで保存先を選択';

  @override
  String get movieSearchLoading => '検索中…';

  @override
  String movieKeptAs(String title, String status) {
    return '「$title」を$statusに保存しました';
  }

  @override
  String get movieKindPeople => '人物';

  @override
  String get moviePersonHint => '俳優・監督の名前';

  @override
  String get movieExploreClear => 'ジャンルを外す';

  @override
  String get moviePeoplePopular => '人気の人物';

  @override
  String get movieLoadMoreFailed => 'これ以上読み込めませんでした';

  @override
  String get movieEndOfList => '以上です';

  @override
  String get movieLoadingMore => '読み込み中';

  @override
  String movieHiddenOwned(int count) {
    return '持っている$count件を非表示中';
  }

  @override
  String movieStreamsOn(String services) {
    return '$servicesで配信';
  }

  @override
  String personNoMatch(String query) {
    return '「$query」という人物は見つかりません';
  }

  @override
  String get personWorks => '作品';

  @override
  String personWorksCount(int count) {
    return '$count作品';
  }

  @override
  String get personGone => 'この人物が見つかりません';

  @override
  String get pageGone => 'これはもう Constelar にありません';

  @override
  String get personNoWorks => 'TMDBに作品がまだありません';

  @override
  String get personDeptActing => '俳優';

  @override
  String get personDeptDirecting => '監督';

  @override
  String get personDeptWriting => '脚本';

  @override
  String get personDeptProduction => '製作';

  @override
  String get personDeptSound => '音楽・音響';

  @override
  String get personDeptCamera => '撮影';

  @override
  String get personDeptEditing => '編集';

  @override
  String get personDeptOther => 'スタッフ';

  @override
  String get personOpenHint => '出演・参加作品を見る';

  @override
  String get searchSettingsTitle => '検索';

  @override
  String get searchHideOwned => '持っている作品を隠す';

  @override
  String get searchHideOwnedBody => 'ライブラリにある作品は検索に表示しません。';

  @override
  String get searchLogos => 'ポスターに配信サービス';

  @override
  String get searchLogosBody => 'お住まいの国の各サービスの公式ロゴ（最新）。';

  @override
  String get personRoleCreator => '企画・原案';

  @override
  String get personRoleSelf => '本人役';

  @override
  String get searchConsoles => 'カバーの下に機種';

  @override
  String get searchConsolesBody => '月の検索で、遊べる機種を表示：PlayStation、Xbox、Switch、PC。';

  @override
  String platformMore(int count) {
    return '+$count';
  }

  @override
  String platformsA11y(String platforms) {
    return '$platformsで遊べる';
  }

  @override
  String myPlatform(String name) {
    return 'あなたのプラットフォーム: $name';
  }

  @override
  String get ownedOn => '購入済み';

  @override
  String get filterOwned => '購入済み';

  @override
  String get bovedaKeep => '保管庫に入れる';

  @override
  String inBovedas(int count) {
    return '$countつの保管庫に';
  }

  @override
  String get ownedLore => '手元にある（パッケージでもDLでも）';

  @override
  String get mediaTitle => 'トレーラーと画像';

  @override
  String get mediaTrailer => 'トレーラー';

  @override
  String mediaImage(int n, int total) {
    return '画像 $n / $total';
  }

  @override
  String get summaryTitle => 'あらすじ';

  @override
  String get readMore => '続きを読む';

  @override
  String get readLess => '閉じる';

  @override
  String get summaryTranslated => '英語から自動翻訳';

  @override
  String get summaryOnlyEnglish => '今は英語のみです';

  @override
  String get storyTitle => 'ストーリー';

  @override
  String developers(int count) {
    return '開発';
  }

  @override
  String publishers(int count) {
    return '販売';
  }

  @override
  String get durationTitle => 'クリア時間の目安';

  @override
  String get durationMain => 'メインストーリー';

  @override
  String get durationExtras => 'メイン＋サブ';

  @override
  String get durationComplete => '100%コンプリート';

  @override
  String durationYours(String yours, String main) {
    return 'メインストーリー約$mainのうち$yoursプレイ済み';
  }

  @override
  String durationCount(int count) {
    return '$count人のプレイヤーより';
  }

  @override
  String get onlineOnlyTitle => 'オンライン専用';

  @override
  String get onlineOnlyBody => 'クリアするストーリーはありません。他のプレイヤーと遊び続けるゲームです。';

  @override
  String get modeSingle => 'シングル';

  @override
  String get modeMulti => 'マルチ';

  @override
  String get modeCoop => '協力';

  @override
  String get modeSplit => '画面分割';

  @override
  String get modeMmo => 'MMO';

  @override
  String get modeRoyale => 'バトロワ';

  @override
  String starsA11y(String stars) {
    return '月5つ中$stars';
  }

  @override
  String get reviewAdd => 'レビューを書く';

  @override
  String get reviewOptional => '任意：月と、よければひとこと';

  @override
  String get reviewStarsOnly => '月だけなら評価として、文章を書けばレビューとして残ります。閉じると保存されます。';

  @override
  String reviewOnlyRating(String stars) {
    return '月5つ中$starsをつけました';
  }

  @override
  String get extrasTitle => 'DLC・追加コンテンツ';

  @override
  String get extraDlc => 'DLC';

  @override
  String get extraExpansion => '拡張版';

  @override
  String get extraStandalone => '単体拡張版';

  @override
  String get extraRemake => 'リメイク';

  @override
  String get extraRemaster => 'リマスター';

  @override
  String get similarExplore => '探索';

  @override
  String get filterPlatform => '機種';

  @override
  String get filterKind => '種類';

  @override
  String get filterGenre => 'ジャンル';

  @override
  String get filterEra => '年代';

  @override
  String get filterTimeLeft => '残り時間';

  @override
  String get filterLength => '長さ';

  @override
  String filterUpTo(String time) {
    return '$time以内';
  }

  @override
  String foundWorlds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countの世界',
      one: '1つの世界',
      zero: '該当する世界なし',
    );
    return '$_temp0';
  }

  @override
  String foundTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count作品',
      one: '1作品',
      zero: '該当作品なし',
    );
    return '$_temp0';
  }

  @override
  String get filterSort => '並び順';

  @override
  String get filterHideOwned => '所持を隠す';

  @override
  String get filtersClear => '絞り込みを解除';

  @override
  String get eraUpcoming => '発売予定';

  @override
  String get era2020s => '2020年代';

  @override
  String get era2010s => '2010年代';

  @override
  String get era2000s => '2000年代';

  @override
  String get era1990s => '1990年代';

  @override
  String get eraClassic => 'クラシック（1990年以前）';

  @override
  String get sortRelevance => '関連度';

  @override
  String get sortPopular => '人気順';

  @override
  String get sortNewest => '新しい順';

  @override
  String get searchExploring => '探索中';

  @override
  String searchHiddenOwned(int count) {
    return '$count件は所持済みのため非表示';
  }

  @override
  String get searchNothingFiltered => 'この条件では見つかりません';

  @override
  String get welcomeTitle => '宇宙が待っている';

  @override
  String get welcomeBody => '月と太陽、ひとつの空に。';

  @override
  String get welcomeSkip => 'アカウントなしで続ける';

  @override
  String get loginArriving => '空を運んでいます…';

  @override
  String loginHello(String name) {
    return 'こんにちは、$nameさん';
  }

  @override
  String get loginReady => '空が届いた。';

  @override
  String get loginStillArriving => '空はまだ届く途中です。少しずつ現れます。';

  @override
  String get loginNoCloud =>
      'ログインしましたが、クラウドが応答しません。プロフィール → 設定 → アカウントから再試行できます。';

  @override
  String get movieSortPopular => '人気順';

  @override
  String get movieSortNewest => '新しい順';

  @override
  String get movieEraUpcoming => '公開予定';

  @override
  String get filterRating => '評価';

  @override
  String ratingAtLeast(int n) {
    return '$n以上';
  }

  @override
  String get filterStreaming => '配信';

  @override
  String get streamersFailed => 'お住まいの国の配信サービスを読み込めませんでした';

  @override
  String get movieStoring => 'ソレンを蓄積中';

  @override
  String get seasonsTitle => 'シーズン';

  @override
  String seasonShort(int n) {
    return 'S$n';
  }

  @override
  String episodeFallback(int n) {
    return '第$n話';
  }

  @override
  String get episodeMarkUpTo => 'ここまで視聴済みにする';

  @override
  String get episodeUnmark => 'ここから未視聴に戻す';

  @override
  String get seasonsFailed => 'エピソードを取得できませんでした。タップして再試行。';

  @override
  String episodeShort(int n) {
    return '第$n話';
  }

  @override
  String get filtersTitle => '絞り込み';

  @override
  String get filtersShow => '結果を見る';

  @override
  String filtersShowExact(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$nString件を見る',
      zero: '見つかりません',
    );
    return '$_temp0';
  }

  @override
  String filtersShowAbout(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '約$nString件を見る';
  }

  @override
  String get searchSeveral => '複数';

  @override
  String filtersOn(int n) {
    return '絞り込み、$n件';
  }

  @override
  String filterRemove(String name) {
    return '$nameを外す';
  }

  @override
  String get movieFiltersHint => 'ジャンル・年代・評価・配信';

  @override
  String get gameFiltersHint => '機種・ジャンル・年代・並び順';

  @override
  String get hidingOwned => '自分のを除く';

  @override
  String get trailerOpenYoutube => 'YouTubeで開く';

  @override
  String get trailerLoading => '予告編を読み込み中';

  @override
  String get searchHistoryTitle => '履歴';

  @override
  String get searchHistoryOpened => '開いたもの';

  @override
  String get searchHistoryQueries => '検索';

  @override
  String get searchHistoryClear => '履歴を消す';

  @override
  String get searchHistoryEmpty => '開いたものや検索したものがここに表示されます。';

  @override
  String get searchOwn => 'ライブラリにあるもの';

  @override
  String searchInWorld(String world) {
    return '$worldで探す';
  }

  @override
  String get searchAsPerson => '人物から探す';

  @override
  String get searchAsTitle => '映画とシリーズから探す';

  @override
  String get searchInAll => 'すべてから探す';

  @override
  String get addOneHour => '1時間追加';

  @override
  String get takeOneHour => '追加した1時間を取り消す';

  @override
  String get notesSaved => '保存済み';

  @override
  String get progressCardHint => 'タップで時間と進行度を変更';

  @override
  String shelfWaitingSince(String title, String when) {
    return '「$title」は$whenから待っている';
  }

  @override
  String get tonightNight => '今夜に';

  @override
  String get tonightAfternoon => '今日の午後に';

  @override
  String get tonightMorning => '今日に';

  @override
  String tonightNextEpisode(int n) {
    return '次は第$n話';
  }

  @override
  String tonightFits(String time) {
    return '今夜に収まる · $time';
  }

  @override
  String tonightGenre(String genre) {
    return 'あなたの好み: $genre';
  }

  @override
  String tonightWaiting(String when) {
    return '$whenから待っている';
  }

  @override
  String tonightStart(String time) {
    return '始めるなら · $time';
  }

  @override
  String tonightProgress(int percent) {
    return '$percent%まで進んだ';
  }

  @override
  String tonightHours(String hours) {
    return '$hours経過';
  }

  @override
  String get tonightStarted => 'もう始めた';

  @override
  String get tonightOwned => 'もう持っている';

  @override
  String get statusArcMore => 'その他';

  @override
  String get statusArcHint => '状態までスライドして離す';

  @override
  String movieEpisodesShort(int count) {
    return '全$count話';
  }

  @override
  String movieEpisodesOf(int seen, int total) {
    return '第$seen/$total話';
  }

  @override
  String get libraryLayoutSection => '表示';

  @override
  String get libraryLayoutCovers => 'カバー';

  @override
  String get libraryLayoutList => 'リスト';

  @override
  String get libraryLayoutSpines => '背表紙';

  @override
  String get libraryGroupByStatus => 'ステータスでまとめる';

  @override
  String personInLibrary(String titles) {
    return 'ライブラリにある作品: $titles';
  }

  @override
  String get sunSky => 'サニーの空';

  @override
  String sunEmbers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り火 $count',
    );
    return '$_temp0';
  }

  @override
  String sunOrbits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '軌道 $count',
    );
    return '$_temp0';
  }

  @override
  String sunOrbitOf(String genre) {
    return '$genreの軌道';
  }

  @override
  String get sunWandering => 'さまよう残り火';

  @override
  String get sunNoGenre => 'ジャンルなし';

  @override
  String get sunDark => '太陽にはまだ残り火がありません。観た映画やシリーズが、そのまわりに一つずつ灯ります。';

  @override
  String get sunTapHint => '残り火をタップして作品を見る';

  @override
  String get sunSeeAll => '空全体を見る';

  @override
  String get sunKeySeen => '観た';

  @override
  String get sunKeyLoved => 'お気に入り';

  @override
  String get sunKeyAsh => '途中でやめた';

  @override
  String get sunAshLine => '途中でやめた作品。戻るときのために灰が残っています。';

  @override
  String sunSeenOn(String date) {
    return '$dateに鑑賞';
  }

  @override
  String sunCardBody(String embers, String orbits) {
    return '$embers・$orbits';
  }

  @override
  String get priorityAction => '並べ替え';

  @override
  String get priorityTitle => '優先順に並べる';

  @override
  String get priorityHint => 'ハンドルをドラッグして、大事なものを上に。';

  @override
  String get priorityHandle => 'ドラッグして並べ替え';

  @override
  String shelfMovedTo(String title, String shelf) {
    return '「$title」を$shelfへ';
  }

  @override
  String get filterOwnedOnly => '持っているものだけ';

  @override
  String get motionSection => '動き';

  @override
  String get animationsTitle => 'アニメーション';

  @override
  String get animationsBody => '空が開く動き、日食、飛ぶカバー。静かな方がよければオフに。';

  @override
  String get skyMoodTitle => '空';

  @override
  String get skyMoodFull => 'フル';

  @override
  String get skyMoodCalm => 'おだやか';

  @override
  String get skyMoodStill => '静止';

  @override
  String get skyMoodFullBody => 'すべての動きを表示。省電力モードでは自動でおだやかになります。';

  @override
  String get skyMoodCalmBody => '動きを抑え、流れ星もなし。バッテリーにやさしい設定です。';

  @override
  String get skyMoodStillBody => '星も月も太陽も動きません。アプリのほかの動きはそのままです。';

  @override
  String get bridgeInSunny => 'サニーで';

  @override
  String get bridgeFromTsuki => 'ツキから';

  @override
  String get bridgeWorldFinished => 'この世界を終えました。物語はサニーへ続きます。';

  @override
  String get bridgeMovieSeen => '見終わりました。生まれた世界がツキで待っています。';

  @override
  String searchCorrected(String title) {
    return '「$title」の結果を表示しています';
  }

  @override
  String get searchCorrectedUse => 'タップしてこの名前で検索';

  @override
  String get yearTitle => 'Constelarでの一年';

  @override
  String yearCardOpen(int year) {
    return '$year年をふりかえる';
  }

  @override
  String yearSoFar(int year) {
    return '$year年、今日まで';
  }

  @override
  String get yearSwipe => 'スワイプしてふりかえる';

  @override
  String yearTsukiStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'の世界が星になった',
    );
    return '$_temp0';
  }

  @override
  String get yearTsukiHours => '時間、世界を渡った';

  @override
  String yearGenre(String genre) {
    return 'あなたの星座：$genre';
  }

  @override
  String yearPlatform(String platform) {
    return '主に$platformで';
  }

  @override
  String get yearBestWorld => '今年の世界';

  @override
  String yearSunnySeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本の映画を観た',
    );
    return '$_temp0';
  }

  @override
  String yearSeriesFinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'シリーズを$count本完走',
    );
    return '$_temp0';
  }

  @override
  String yearSeriesOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本のシリーズを完走',
    );
    return '$_temp0';
  }

  @override
  String get yearScreenTime => '時間、スクリーンの前で';

  @override
  String yearScreenDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '休まずに、まる$count日以上。',
    );
    return '$_temp0';
  }

  @override
  String yearPeakMonth(String month) {
    return 'あなたの月：$month';
  }

  @override
  String yearDirector(String name, int count) {
    return '$nameの作品を$count本観た';
  }

  @override
  String get yearBestWork => '今年いちばんの作品';

  @override
  String get yearStreak => '日連続：今年いちばん長い連続記録';

  @override
  String yearActiveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '今年、光のあった日：$count日',
    );
    return '$_temp0';
  }

  @override
  String get yearGathered => '集めた光';

  @override
  String yearSkyTitle(int year) {
    return 'あなたの$year年の空';
  }

  @override
  String get yearSkyLegend => 'ひとつひとつの光が、終えた世界や観た作品。その日の場所に。';

  @override
  String get yearStarsLabel => '星';

  @override
  String get yearSeenLabel => '観た作品';

  @override
  String get yearDaysLabel => '光の日';

  @override
  String get yearShare => 'シェア';

  @override
  String yearShareText(int year) {
    return 'Constelarでの私の$year年';
  }

  @override
  String get yearShareFailed => '画像をシェアできませんでした';

  @override
  String get shareSky => '自分の空を共有';

  @override
  String get shareSkyText => 'Constelarの私の空';

  @override
  String get yearCardSky => '私の空';

  @override
  String get yearCardSummary => 'まとめ';

  @override
  String get yearCardWorld => '今年の世界';

  @override
  String get yearCardMovie => '今年の映画';

  @override
  String get yearCardSeries => '今年のシリーズ';

  @override
  String get yearCardPlayed => 'プレイ時間';

  @override
  String get yearCardWatched => '視聴時間';

  @override
  String get yearCardStreak => '連続日数';

  @override
  String get shareCard => 'カードを共有';

  @override
  String get shareWithReview => 'レビューも入れる';

  @override
  String shareCardText(String title) {
    return 'Constelarの「$title」';
  }

  @override
  String get yearEmpty => 'あなたの一年は輝きはじめたばかり。光が増えたらまた来てください。';

  @override
  String get steamTitle => 'Steamから';

  @override
  String get steamBody => 'あなたのゲームを、プレイ時間ごと。';

  @override
  String get steamHint => 'プロフィールのリンク、名前、番号';

  @override
  String get steamPublic => 'ゲームの詳細を公開にしてください：Steamの「プロフィールを編集」→「プライバシー設定」。';

  @override
  String get steamFind => 'ゲームを探す';

  @override
  String get steamReading => 'Steamライブラリを見ています';

  @override
  String get steamSaving => 'ゲームを取り込んでいます';

  @override
  String get steamMissing => 'Steamにそのプロフィールはありません。プロフィールの完全なリンクを試してください。';

  @override
  String get steamPrivate =>
      'このプロフィールはゲームを公開していません。Steamの「プロフィールを編集」→「プライバシー設定」で「ゲームの詳細」を公開にして、もう一度お試しください。';

  @override
  String get steamOffline => 'Steamに問い合わせできませんでした。少し待ってからもう一度お試しください。';

  @override
  String steamFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Steamに$count本',
      zero: 'Steamにゲームはありません',
    );
    return '$_temp0';
  }

  @override
  String steamFresh(int fresh, int played) {
    return '新しいもの$fresh本、プレイ済み$played本';
  }

  @override
  String steamBetter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'すでにある$count本がより詳しくなります',
    );
    return '$_temp0';
  }

  @override
  String get steamNothingNew => 'すべてライブラリにあります';

  @override
  String get steamStatusNote =>
      'この1か月に遊んだものはプレイ中、残りは時間つきで積みゲーとして届きます。クリアしたかどうかはSteamではわからないので、自分で付けてください。';

  @override
  String steamBringPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '遊んだ$count本を取り込む',
    );
    return '$_temp0';
  }

  @override
  String steamBringAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '新しい$count本をすべて取り込む',
    );
    return '$_temp0';
  }

  @override
  String get steamUpdate => 'プレイ時間を更新';

  @override
  String get steamOther => '別のプロフィール';

  @override
  String steamDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本が届きました',
      zero: '新しいものはありません',
    );
    return '$_temp0';
  }

  @override
  String get steamMissingHint => 'ツキで手動で探せます。';

  @override
  String get steamAgain => 'もう一度Steamを見る';

  @override
  String get importSection => 'これまでの記録を取り込む';

  @override
  String get importTitle => 'LetterboxdまたはIMDbから';

  @override
  String get importBody => '観た作品を日付・評価・レビューごと、そして観たいリストも。';

  @override
  String get importHowLetterboxd => 'ウェブの設定、データ、エクスポートから届くZIPをここで選んでください。';

  @override
  String get importHowImdb =>
      'ウェブで評価またはウォッチリストを開いてエクスポートし、CSVをここで選んでください。両方あるときは一つずつ。';

  @override
  String get importChoose => 'ファイルを選ぶ';

  @override
  String get importRunning => '記録を取り込み中';

  @override
  String importProgress(int looked, int total, int added) {
    return '$looked / $total · 新しく$added本';
  }

  @override
  String get importKeepUsing => '取り込み中もアプリを使えます。';

  @override
  String get importStop => '止める';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本が届きました',
      zero: '新しいものはありません',
    );
    return '$_temp0';
  }

  @override
  String importUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'すでにあった$count本がより詳しくなりました',
    );
    return '$_temp0';
  }

  @override
  String importMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本が見つかりませんでした',
    );
    return '$_temp0';
  }

  @override
  String get importMissingHint => 'サニーで手動で探せます。';

  @override
  String get importAgain => '別のファイルを取り込む';

  @override
  String get importEmpty =>
      '映画もシリーズも入っていません。Letterboxdのエクスポート（ZIPかCSV）、またはIMDbのCSVを選んでください。';

  @override
  String get importOffline => '接続が切れました。届いた分は保存済みです。もう一度試すと続きから取り込みます。';

  @override
  String get importRetry => 'もう一度';

  @override
  String get seasonMarkWhole => 'シーズンを観た';

  @override
  String get seasonSeenWhole => 'シーズン視聴済み';

  @override
  String get seriesKeptWatching => '視聴中に追加しました';

  @override
  String get widgetLit => '今日は記録済み';

  @override
  String get widgetAtRisk => '今日つなげよう';

  @override
  String get widgetOut => '今日から始めよう';

  @override
  String widgetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '日連続',
    );
    return '$_temp0';
  }

  @override
  String get widgetNothing => '進行中のものはありません。視聴中・攻略中の作品がここに表示されます。';

  @override
  String get moonNew => '新月';

  @override
  String get moonWaxingCrescent => '三日月';

  @override
  String get moonFirstQuarter => '上弦の月';

  @override
  String get moonWaxingGibbous => '十三夜月';

  @override
  String get moonFull => '満月';

  @override
  String get moonWaningGibbous => '寝待月';

  @override
  String get moonLastQuarter => '下弦の月';

  @override
  String get moonWaningCrescent => '有明月';

  @override
  String get spoilerTap => 'タップして表示';

  @override
  String get spoilerNotSeen => '未視聴';

  @override
  String get spoilerEnding => '結末に触れている可能性';

  @override
  String get spoilersSection => 'ネタバレ';

  @override
  String get spoilersTitle => 'ネタバレを防ぐ';

  @override
  String get spoilersBody => '次に観るエピソードより先の内容を隠します。タップで表示できます。';

  @override
  String get myStreamersTitle => 'マイ配信サービス';

  @override
  String get myStreamersPick => '配信サービスを選ぶ';

  @override
  String get myStreamersBody =>
      '契約中のサービスを選ぶと、各作品で観られるかどうかが表示され、検索もそのサービスだけに絞れます。';

  @override
  String watchOnMine(String names) {
    return '$namesで観られます';
  }

  @override
  String get watchNotMine => '契約中のサービスにはありません';

  @override
  String streamersMore(String name, int count) {
    return '$name ほか$count件';
  }

  @override
  String get searchOffline => 'オフライン';

  @override
  String get searchOfflineBody => 'インターネットに接続して、もう一度お試しください。アプリに戻ると自動で再試行します。';

  @override
  String get searchSlow => '検索に時間がかかりすぎました';

  @override
  String get searchSlowBody => 'しばらく使われていないと、起動に時間がかかることがあります。もう一度お試しください。';

  @override
  String get searchServerBody => 'こちら側の問題です。しばらくしてからもう一度お試しください。';

  @override
  String get searchWaking => '少々お待ちください。数秒かかることがあります…';

  @override
  String sunsA11y(String stars) {
    return '太陽5つ中$stars';
  }

  @override
  String llegadaTitle(String service) {
    return '$serviceで配信開始';
  }

  @override
  String llegadaBody(String title) {
    return '見たいリストの「$title」が配信されました。';
  }

  @override
  String llegadasManyTitle(int count) {
    return '見たいリストの$count作品が配信されました';
  }

  @override
  String get llegadasManyBody => 'タップして確認しましょう。';

  @override
  String get llegadaChannel => '配信開始のお知らせ';

  @override
  String get llegadaChannelBody => '見たいリストの作品があなたのサービスで配信されたとき。';

  @override
  String get respaldoSection => 'バックアップ';

  @override
  String get respaldoTitle => 'ライブラリをファイルに';

  @override
  String get respaldoBody =>
      'ワールド、シネマ、セロン、簒奪者、保管庫、旅路をすべて好きな場所に保存して、この端末や別の端末に戻せます。アカウントは不要です。';

  @override
  String get respaldoSave => 'バックアップを保存';

  @override
  String get respaldoBring => '復元';

  @override
  String get respaldoBringTitle => 'このバックアップを復元しますか？';

  @override
  String get respaldoBringBody => '今あるデータに追加され、それぞれ最新の版が残ります。何も削除されません。';

  @override
  String get respaldoBrought => 'バックアップを復元しました';

  @override
  String respaldoBroughtDetail(int worlds, int titles) {
    return 'ファイル内：ワールド$worlds件、作品$titles件';
  }

  @override
  String get respaldoNotOne => 'Constelarのバックアップではありません';

  @override
  String get respaldoSaveFailed => 'バックアップを保存できませんでした';

  @override
  String get respaldoBringFailed => 'バックアップを復元できませんでした';

  @override
  String get movieNameMovie => '映画のタイトル';

  @override
  String get movieNameSeries => 'シリーズのタイトル';

  @override
  String cineWeekSolen(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString ソレン';
  }

  @override
  String get cineWeekQuiet => '何か観るとその日が灯ります';

  @override
  String get tsukiEpithet => '世界の月';

  @override
  String homeWeekSeron(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString Seron';
  }

  @override
  String get tsukiWeekQuiet => '世界を進めるとその日が灯ります';

  @override
  String get navExplore => '探索';

  @override
  String get exploreMoviesNow => '今話題の映画';

  @override
  String get exploreSeriesNow => '今話題のシリーズ';

  @override
  String get exploreUpcomingMovies => '近日公開';

  @override
  String exploreOn(String name) {
    return '$nameで';
  }

  @override
  String get exploreDecadeBest => 'この10年のベスト';

  @override
  String get exploreClassics => '名作';

  @override
  String get exploreCartoons => 'アニメーション：ディズニー、ピクサーほか';

  @override
  String get exploreCartoonsBest => '歴代アニメーション映画のベスト';

  @override
  String get movieFilterCartoons => 'ディズニー、ピクサーほか';

  @override
  String exploreTopWeek(int count) {
    return '今週のトップ$count';
  }

  @override
  String exploreTopYear(int count) {
    return '今年のトップ$count';
  }

  @override
  String exploreRank(int n) {
    return '$n位';
  }

  @override
  String get exploreBecauseShort => 'お気に入りから';

  @override
  String get exploreRenewFailed => '新しい作品を取得できませんでした。接続を確認してください。';

  @override
  String get surpriseTitle => 'おまかせ';

  @override
  String get surpriseTitles => 'あなたのための一本';

  @override
  String get surpriseWorlds => 'あなたのための世界';

  @override
  String get surpriseLuck => '高評価の中から';

  @override
  String get surpriseAgain => 'もう一度';

  @override
  String get surpriseAgainWorld => 'もう一度';

  @override
  String get surpriseNothing => '今回は新しい作品が見つかりませんでした。';

  @override
  String get surpriseFailed => '流れ星が迷子になりました。接続を確認してください。';

  @override
  String exploreTonightMovies(String time) {
    return '$time以内の映画';
  }

  @override
  String exploreTonightSeries(int minutes) {
    return '1話$minutes分以内';
  }

  @override
  String exploreTonightWorlds(int hours) {
    return '$hours時間以内でクリア';
  }

  @override
  String get exploreOnMine => '利用中の配信サービス';

  @override
  String get filterShort => '一晩で楽しめる';

  @override
  String get exploreCartoonsKind => 'アニメ';

  @override
  String get exploreCartoonSeries => 'アニメシリーズ';

  @override
  String get exploreCartoonSeriesBest => '最高のアニメシリーズ';

  @override
  String get exploreTensBest => '2010年代のベスト';

  @override
  String exploreTopOn(int count, String name) {
    return '$nameのトップ$count';
  }

  @override
  String get surpriseMovie => 'あなたのために選んだ映画';

  @override
  String get surpriseSeries => 'あなたのために選んだシリーズ';

  @override
  String get surpriseCartoon => 'あなたのために選んだアニメ';

  @override
  String surpriseWorldOn(String name) {
    return 'あなたのために選んだ$nameの世界';
  }

  @override
  String get asideAction => '興味なし';

  @override
  String get asideDone => 'もう表示しません';

  @override
  String get asideTitle => '興味のないもの';

  @override
  String get asideBody => '「探索」と「おまかせ」には表示されません。タップすると、また表示されるようになります。';

  @override
  String asideBring(String title) {
    return '$titleをまた表示する';
  }

  @override
  String get asideNone => 'ここには何もありません。すべてまた表示されます。';

  @override
  String get exploreUpcomingWorlds => '近日発売';

  @override
  String episodesEarlier(int count) {
    return '前の$count話を見る';
  }

  @override
  String episodesMore(int count) {
    return 'あと$count話を見る';
  }

  @override
  String get weekTitle => '今週のまとめ';

  @override
  String weekSpan(String from, String to) {
    return '$from〜$to';
  }

  @override
  String weekDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'クリア',
    );
    return '$_temp0';
  }

  @override
  String weekSeen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '視聴',
    );
    return '$_temp0';
  }

  @override
  String get weekHours => '時間';

  @override
  String get weekHighlight => '今週の光';

  @override
  String weekMore(String hours) {
    return '先週より$hours多い';
  }

  @override
  String weekLess(String hours) {
    return '先週より$hours少ない';
  }

  @override
  String get weekSame => '先週と同じ';

  @override
  String weekDaysLit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '7日中$count日に光',
    );
    return '$_temp0';
  }

  @override
  String get weekWorlds => '旅した世界';

  @override
  String get weekStars => 'クリアした世界';

  @override
  String get weekWatched => '観たもの';

  @override
  String get weekNoticeTitle => '今週のまとめの通知';

  @override
  String get weekNoticeBody => '日曜日の午後に、月曜から日曜までに灯したものをお知らせします。';

  @override
  String get weekNotice => '今週のまとめができました';

  @override
  String get weekNoticeText => '月曜から日曜までに灯したものを見てみましょう。';

  @override
  String get weekChannel => '今週のまとめ';

  @override
  String get weekChannelBody => '日曜日の午後に届く一週間のまとめ。';

  @override
  String exploreBecause(String title) {
    return '「$title」が好きなあなたへ';
  }

  @override
  String exploreBestOf(String genre) {
    return '$genreの名作';
  }

  @override
  String hoursAhead(String hours) {
    return '残り約$hours';
  }

  @override
  String hoursAheadExtras(String hours) {
    return 'サブ込みで残り約$hours';
  }

  @override
  String storyLength(String hours) {
    return '本編約$hours';
  }

  @override
  String sagaTitle(String name) {
    return '$nameシリーズ';
  }

  @override
  String get sagaHere => 'この作品';

  @override
  String get studioWorks => '作品';

  @override
  String get studioLabel => 'スタジオ';

  @override
  String get studioNoWorlds => 'このスタジオの作品はまだありません';

  @override
  String get storesTitle => '入手先';

  @override
  String storesYours(String platform) {
    return 'あなたの$platform向け';
  }

  @override
  String get sessionStart => 'この世界を灯す';

  @override
  String get sessionStartHint => '過ごしている間の時間を数えます';

  @override
  String sessionElsewhere(String title) {
    return '$titleを消してこちらを灯す';
  }

  @override
  String get sessionLit => '灯っています';

  @override
  String get sessionEnd => '消す';

  @override
  String sessionAdded(String hours, String title) {
    return '$titleに+$hours';
  }

  @override
  String get sessionTooShort => '数分だけでした：追加なし';

  @override
  String sessionLongTitle(String hours) {
    return '$hours灯っていましたか？';
  }

  @override
  String get sessionLongBody => '長い間灯ったままでした。この時間を追加しますか？';

  @override
  String get sessionLongAdd => '追加';

  @override
  String get sessionLongDrop => '追加しない';

  @override
  String get sessionLongDropped => '消灯しました：追加なし';

  @override
  String get statsFavorite => 'お気に入りの世界';

  @override
  String get statsAheadTitle => 'これから待っているもの';

  @override
  String statsAheadBody(int count) {
    return '進行中と未着手の$countつの世界のストーリー';
  }

  @override
  String get statsAheadShortest => 'いちばん短い未着手の世界';

  @override
  String get sessionNote => 'メモする';

  @override
  String get sessionLog => 'プレイを記録';

  @override
  String get sessionEdit => '記録を編集';

  @override
  String get sessionNoteHint => '起きたこと、どこまで進んだか…（任意）';

  @override
  String get sessionDelete => '記録を削除';

  @override
  String sessionDeleted(String hours) {
    return '記録を削除しました：−$hours';
  }

  @override
  String get sessionLess => '時間を減らす';

  @override
  String get sessionMore => '時間を増やす';

  @override
  String get dayYesterday => '昨日';

  @override
  String get dayBefore => '前の日';

  @override
  String get dayAfter => '次の日';

  @override
  String historySession(String hours) {
    return '$hoursプレイ';
  }

  @override
  String get sessionChannel => '灯した世界';

  @override
  String get sessionChannelBody => '灯している世界の時計';

  @override
  String get sessionNoticeBody => '灯っています · 時間はプレイ時間に加算されます';

  @override
  String get aboutTitle => 'Constelarについて';

  @override
  String get aboutCard => 'プライバシー、クレジット、バージョン';

  @override
  String aboutVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String get aboutTagline => 'ゲームと映画、あなたの宇宙';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get privacyPolicyHint => '保存する内容、場所、削除の方法（英語）';

  @override
  String get aboutDelete => 'アカウントの削除';

  @override
  String get aboutDeleteHint => 'アプリまたはウェブから';

  @override
  String get aboutPrivacy => 'プライバシー';

  @override
  String get aboutCredits => 'クレジット';

  @override
  String get aboutLicenses => 'オープンソースライセンス';

  @override
  String get aboutLicensesHint => 'Constelarが利用しているもの';

  @override
  String get creditGames => 'ゲーム';

  @override
  String get creditGamesBody => 'データと画像：IGDB.com。あらすじの翻訳：Google。';

  @override
  String get creditMovies => '映画とシリーズ';

  @override
  String get creditTrailers => '予告編';

  @override
  String get creditTrailersBody => 'YouTube';

  @override
  String get creditSky => '月と太陽';

  @override
  String get linkFailed => 'リンクを開けませんでした';

  @override
  String get constelacionOrion => 'オリオン座';

  @override
  String get constelacionOsaMayor => '北斗七星';

  @override
  String get constelacionCasiopea => 'カシオペヤ座';

  @override
  String get constelacionCruzDelSur => '南十字星';

  @override
  String get constelacionEscorpio => 'さそり座';

  @override
  String get constelacionLira => 'こと座';

  @override
  String get festivityChristmas => 'クリスマス';

  @override
  String get festivityNewYear => 'お正月';

  @override
  String get festivityValentine => 'バレンタイン';

  @override
  String get festivityHalloween => 'ハロウィン';

  @override
  String get greetingChristmas => 'メリークリスマス';

  @override
  String get greetingNewYear => 'あけましておめでとう';

  @override
  String get greetingValentine => 'ハッピーバレンタイン';

  @override
  String get greetingHalloween => 'ハッピーハロウィン';

  @override
  String get filterFestivity => '季節の行事';

  @override
  String get seasonTouches => '季節の演出';

  @override
  String get seasonTouchesBody => 'クリスマスの雪、お正月の花火など、その日だけの演出。';

  @override
  String explorePlayOn(String festivity) {
    return '$festivityに遊びたいゲーム';
  }

  @override
  String exploreWatchOn(String festivity) {
    return '$festivityに観たい作品';
  }

  @override
  String searchUnderstood(String what) {
    return '$whatを表示中';
  }

  @override
  String searchAsTyped(String query) {
    return '「$query」をタイトルで検索';
  }

  @override
  String searchMaybe(String what) {
    return '$whatをお探しですか？ すべて見る';
  }

  @override
  String searchElsewhere(String what, String world) {
    return '$whatは$worldにあります';
  }

  @override
  String get travTitleFilmsWeek => '今週の上映';

  @override
  String get travTitleFilmsMonth => '今月のマラソン';

  @override
  String get travTitleLightWeek => '陽だまりの一週間';

  @override
  String get travTitleLightMonth => 'サニーの一か月';

  @override
  String get travTitleSunnyDays => '沈まない太陽';

  @override
  String get travTitleSeries => '最終話まで';

  @override
  String travTitleSunnyGenre(String genre) {
    return '$genreの光';
  }

  @override
  String get travTitleKept => '待っていた一本';

  @override
  String get travTitleClassic => 'いにしえの光';

  @override
  String travDescFilms(int count, String when) {
    return '$when映画を$count本見る';
  }

  @override
  String travDescLight(int count, String when) {
    return '$when映画とシリーズを$count時間見る';
  }

  @override
  String travDescSunnyDays(int count, String when) {
    return '$when$count日、何かを見る';
  }

  @override
  String travDescSeries(String when) {
    return '$whenシリーズを1つ見終える';
  }

  @override
  String travDescSunnyGenre(String genre, String when) {
    return '$when$genreの映画を見るか、シリーズを見終える';
  }

  @override
  String travDescKept(String when) {
    return '$when「見たい」にあった作品を見る、または見始める';
  }

  @override
  String travDescClassic(String when) {
    return '${when}1990年より前の映画を見る';
  }

  @override
  String get travesiasIntroSunny => '毎週、毎月、サニーが道を照らす。歩き切った者がそのソレンを得る。';

  @override
  String travesiaNoticeSolen(String title, String amount) {
    return '旅路達成 · $title · +$amountソレン';
  }

  @override
  String get firstStepsSkip => 'スキップ';

  @override
  String get firstStepsNext => '次へ';

  @override
  String get firstStepsLook => 'まずは見てまわる';

  @override
  String firstStepsPage(int page, int count) {
    return '$countページ中$pageページ';
  }

  @override
  String get firstStepsTsukiTitle => 'ツキはゲームを守る月';

  @override
  String get firstStepsTsukiBody =>
      '遊んでいるもの、クリアしたもの、積んでいるものを記そう。一時間ごとに、月のエネルギーSeronが満ちる。';

  @override
  String firstStepsPerHour(int count) {
    return '1時間プレイで+$count Seron';
  }

  @override
  String firstStepsPerGame(int count) {
    return 'ゲームをクリアで+$count';
  }

  @override
  String get firstStepsSunnyTitle => 'サニーは映画とシリーズを守る太陽';

  @override
  String get firstStepsSunnyBody =>
      '観たものを記し、星をつけ、シリーズは一話ずつ追いかけよう。観たものすべてが、太陽の光ソレンになる。';

  @override
  String get firstStepsPerMinute => '1分の視聴で+1 ソレン';

  @override
  String firstStepsPerMovie(int count) {
    return '映画1本ごとに+$count';
  }

  @override
  String get firstStepsUsurpadores => '簒奪者';

  @override
  String get firstStepsUsurpadoresTitle => 'Seronを狙う者たち';

  @override
  String firstStepsUsurpadoresBody(String name) {
    return '彼らは簒奪者。クリアしたゲームで現れる者もいれば、見た作品で現れる者もいて、それぞれの物語を語る。最初の一本をクリアすると、$nameがやって来る。';
  }

  @override
  String firstStepsToReveal(int count) {
    return '$count人が待っている';
  }

  @override
  String get firstStepsBeginTitle => 'どこから始める？';

  @override
  String get firstStepsBeginBody => 'ホームからいつでも行き来できる。';

  @override
  String get firstStepsSunnyChoice => '映画かシリーズから';

  @override
  String get firstStepsSunnyChoiceBody => '観た作品を探して、サニーに加えよう。';

  @override
  String get firstStepsTsukiChoice => 'ゲームから';

  @override
  String get firstStepsTsukiChoiceBody => '遊んだゲームを探して、ツキに加えよう。';

  @override
  String get firstStepsImport => 'ほかのアプリの履歴を取り込む';

  @override
  String get firstStepsAgain => 'はじめの案内を見る';

  @override
  String get firstStepsAgainHint => 'ツキ、サニー、簒奪者とは';

  @override
  String get travWhenChristmas => 'クリスマスに';

  @override
  String get travWhenNewYear => '年末年始に';

  @override
  String get travWhenValentine => 'バレンタインに';

  @override
  String get travWhenHalloween => 'ハロウィンに';

  @override
  String get travChristmasTsuki => '月で過ごす休暇';

  @override
  String get travChristmasSunny => '家族で映画を';

  @override
  String get travNewYearTsuki => '一年の締めくくり';

  @override
  String get travNewYearSunny => '年越しマラソン';

  @override
  String get travValentineTsuki => '世界とのデート';

  @override
  String get travValentineSunny => 'ふたりの上映会';

  @override
  String get travHalloweenTsuki => '虚無の夜';

  @override
  String get travHalloweenSunny => '真夜中の上映会';

  @override
  String travDescSunnyGenreMany(String genre, int count, String when) {
    return '$when$genreの映画やシリーズを$count本見終える';
  }

  @override
  String get wordsUnsaved => '保存していない文章';

  @override
  String get wordsDiscard => '破棄';

  @override
  String get logrosTitle => '実績';

  @override
  String logrosOf(int n, int total) {
    return '$n / $total';
  }

  @override
  String logrosHave(int n, int total) {
    return '実績 $n / $total';
  }

  @override
  String get logrosHere => 'このあたりで取れるもの';

  @override
  String logrosAll(int n) {
    return '$n個すべて見る';
  }

  @override
  String get logrosVeiled => '今はまだ秘密';

  @override
  String get logrosVeiledBody => '物語のネタバレかもしれません。タップすると表示します。';

  @override
  String get logrosMissable => '取り逃しあり';

  @override
  String get logrosShowAll => 'すべて';

  @override
  String get logrosShowLeft => '未取得';

  @override
  String get logrosShowStory => 'ストーリー';

  @override
  String logrosHours(String hours) {
    return '全部で約$hours';
  }

  @override
  String logrosRuns(int n) {
    return '$n周';
  }

  @override
  String get logrosWhole => '100 %にする';

  @override
  String get logrosTrophies => 'トロフィー';

  @override
  String logrosHaveTrophies(int n, int total) {
    return 'トロフィー $n / $total';
  }

  @override
  String get logrosWhere => 'どこで遊んでいますか？';

  @override
  String logrosNone(String platform) {
    return '$platformには実績がありません。';
  }

  @override
  String logrosBorrowed(String from, String platform) {
    return '$fromのリストです。$platformでは一部異なることがあります。';
  }

  @override
  String logrosRare(String percent) {
    return 'レア：取得率 $percent';
  }

  @override
  String get logrosPlatino => 'プラチナ';

  @override
  String get logrosOro => 'ゴールド';

  @override
  String get logrosPlata => 'シルバー';

  @override
  String get logrosBronce => 'ブロンズ';

  @override
  String get caminoOffer => 'この世界には道のりがあります';

  @override
  String caminoOfferBody(String title) {
    return '$title。たどり着いた場所だけが見えます。';
  }

  @override
  String get caminoStory => 'ストーリーの道のり';

  @override
  String caminoStarts(int n, String stop) {
    return '$nか所、始まりは$stop';
  }

  @override
  String get caminoOfferGo => 'これで始める';

  @override
  String get caminoOfferMine => '自分で書く';

  @override
  String get caminoUse => 'この世界には道のりがあります';

  @override
  String get caminoUseBody => '使うと、記録した場所に名前がつきます';

  @override
  String get caminoNames => 'この先の名前を見る';

  @override
  String get caminoNamesHide => 'この先の名前を隠す';

  @override
  String get caminoNamesBody => 'もっと先にいるなら、見つけてタップ';

  @override
  String get hallazgosTitle => '見つけるもの';

  @override
  String get hallazgosItems => '収集要素';

  @override
  String get hallazgosBosses => 'ボス';

  @override
  String get hallazgosEnds => 'エンディング';

  @override
  String get hallazgosBossVeiled => 'まだ見ぬボス';

  @override
  String get hallazgosEndVeiled => 'まだ見ぬエンディング';

  @override
  String get hallazgosVeiledBody => 'タップで名前を表示';

  @override
  String get hallazgosOneMore => '1つ増やす';

  @override
  String get hallazgosOneLess => '1つ減らす';

  @override
  String get hallazgosAll => 'すべて見る';

  @override
  String get hallazgosSaves => '手動セーブあり';

  @override
  String get hallazgosAgain => 'ニューゲーム＋';

  @override
  String get lastTimeTitle => '前回';

  @override
  String lastTimeAgo(int count) {
    return '$count日前';
  }

  @override
  String lastTimeHours(String hours) {
    return 'プレイ時間 $hours';
  }

  @override
  String lastTimeLogros(int count) {
    return '実績を$count個獲得';
  }

  @override
  String hallazgosMore(int n) {
    return '残り$n件';
  }

  @override
  String lastTimeTrophies(int count) {
    return 'トロフィーを$count個獲得';
  }

  @override
  String get rangoTitle => 'ランク';

  @override
  String get rangoSeasonsTitle => 'シーズン';

  @override
  String get rangoInvite => '調子を記録しよう：変わるたびに星がひとつ灯る';

  @override
  String get rangoInviteSeasons => '調子を記録しよう：シーズンごとに星がひとつ灯る';

  @override
  String rangoSeason(int n) {
    return 'シーズン$n';
  }

  @override
  String rangoSeasons(int n) {
    return '$nシーズン';
  }

  @override
  String rangoTier(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'rookie': 'ルーキー',
      'iron': 'アイアン',
      'copper': 'カッパー',
      'bronze': 'ブロンズ',
      'silver': 'シルバー',
      'gold': 'ゴールド',
      'platinum': 'プラチナ',
      'emerald': 'エメラルド',
      'diamond': 'ダイヤモンド',
      'ascendant': 'アセンダント',
      'immortal': 'イモータル',
      'radiant': 'レディアント',
      'master': 'マスター',
      'grandmaster': 'グランドマスター',
      'champion': 'チャンピオン',
      'grandChampion': 'グランドチャンピオン',
      'supersonic': 'スーパーソニックレジェンド',
      'challenger': 'チャレンジャー',
      'predator': 'プレデター',
      'other': '$key',
    });
    return '$_temp0';
  }

  @override
  String rangoPlace(String place) {
    return '$place';
  }

  @override
  String get rangoYourBest => '自己最高';

  @override
  String rangoBest(String rank, String day) {
    return '自己最高：$rank（$day）';
  }

  @override
  String get rangoBestNow => 'これまでで最高';

  @override
  String rangoWon(int n) {
    return '$n勝';
  }

  @override
  String rangoDrawn(int n) {
    return '$n分';
  }

  @override
  String rangoLost(int n) {
    return '$n敗';
  }

  @override
  String rangoRaces(int n) {
    return '$n勝';
  }

  @override
  String get rangoChanged => 'ランクが変わった';

  @override
  String get rangoTell => '今の順位を記録';

  @override
  String get rangoWhich => '今のランクは？';

  @override
  String get rangoHow => '今シーズンの調子は？';

  @override
  String get rangoLevel => 'レベル';

  @override
  String get rangoPractice => '練習したいことは？（任意）';

  @override
  String get rangoMissing => '足りないものは？（任意）';

  @override
  String get rangoNewSeason => '新しいシーズンが始まった';

  @override
  String rangoSameSeason(int n) {
    return 'まだシーズン$n';
  }

  @override
  String get rangoSeasonNumber => 'シーズン';

  @override
  String get rangoOthers => 'ランクが違う';

  @override
  String get rangoNames => 'ランク名（低い順）';

  @override
  String get rangoNamesHint => '「、」で区切る';

  @override
  String get rangoLevels => '各ランクのレベル数';

  @override
  String get rangoNone => 'なし';

  @override
  String get rangoOneTop => 'レベル1が一番上';

  @override
  String get rangoOk => '完了';

  @override
  String get rangoYourPlace => '順位';

  @override
  String get rangoTeams => '参加数';

  @override
  String get rangoWins => '勝ち';

  @override
  String get rangoDraws => '引き分け';

  @override
  String get rangoLosses => '負け';

  @override
  String get rangoRaceWins => '優勝回数';

  @override
  String get rangoByStops => '章で記録する';

  @override
  String get rangoByRank => 'ランクで記録';

  @override
  String get rangoBySeasons => 'シーズンで記録';

  @override
  String rangoStill(String rank) {
    return '今も$rank？';
  }

  @override
  String get rangoMoved => '変わった';

  @override
  String get rangoNote => 'メモ';

  @override
  String rangoSaved(String what) {
    return '記録しました：$what';
  }

  @override
  String get rangoRemove => '削除';

  @override
  String get rangoRemoved => '星を削除しました';

  @override
  String get rangoClear => 'すべて消す';

  @override
  String get rangoCleared => '消しました';

  @override
  String get rangoStars => '星';

  @override
  String get rangoLadder => 'このゲームのランク';
}
