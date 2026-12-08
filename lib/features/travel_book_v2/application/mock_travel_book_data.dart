import '../../../core/database/daos/trip_dao.dart';
import 'travel_book_source_service.dart';

// Run `dart tool/download_mock_travel_images.dart` first to get the photos into /tmp/mock_travel_book/

final mockTripSummary = TripSummary(
  id: 'mock_trip_1',
  title: 'Dünya Turum: Kültürlerin İzinde',
  coverPhotoPath: '/tmp/mock_travel_book/ayasofya.jpg',
  createdAt: DateTime(2023, 5, 12),
  startDate: DateTime(2023, 5, 12),
  endDate: DateTime(2023, 6, 18),
  memoryCount: 7,
  photoCount: 7,
  placeCount: 6,
  lastMemoryAt: DateTime(2023, 6, 18, 7, 0),
);

final mockMemories = [
  // 1. Istanbul - Ayasofya
  SourceMemory(
    id: 'mem1',
    title: 'Tarihin Kalbinde: Ayasofya',
    note:
        'Yıllar sonra tekrar Ayasofya\'da olmak bambaşka bir his. Devasa kubbenin altındayken insan hem küçüklüğünü hem de tarihin ihtişamını aynı anda hissediyor. Işık huzmeleri içeri süzülürken zaman adeta durdu.',
    date: DateTime(2023, 5, 12, 10, 30),
    poiName: 'Ayasofya Camii',
    poiLat: 41.0082,
    poiLon: 28.9784,
    placeId: 'ist_1',
    placeName: 'İstanbul',
    countryId: 'TR',
    countryName: 'Türkiye',
  ),
  // 2. Istanbul - Topkapi
  SourceMemory(
    id: 'mem2',
    title: 'Sarayın Gizemli Koridorları',
    note:
        'Topkapı Sarayı\'nın avlularında dolaşırken Osmanlı\'nın yüzyıllar süren hikayesine tanıklık ettim. Boğaz manzarasına karşı içtiğim yorgunluk kahvesi ise günün en güzel ödülüydü.',
    date: DateTime(2023, 5, 13, 14, 0),
    poiName: 'Topkapı Sarayı',
    poiLat: 41.0115,
    poiLon: 28.9833,
    placeId: 'ist_1',
    placeName: 'İstanbul',
    countryId: 'TR',
    countryName: 'Türkiye',
  ),
  // 3. Konya - Mevlana
  SourceMemory(
    id: 'mem3',
    title: 'Huzurun Başkenti: Mevlana',
    note:
        '"Ne olursan ol yine gel" çağrısına uyup kendimi bu huzur dolu dergahta buldum. İçerideki mistik atmosfer ve ney sesi insanın ruhunu dinlendiriyor. Gerçekten manevi bir uyanış.',
    date: DateTime(2023, 5, 18, 11, 15),
    poiName: 'Mevlana Müzesi',
    poiLat: 37.8707,
    poiLon: 32.5050,
    placeId: 'kon_1',
    placeName: 'Konya',
    countryId: 'TR',
    countryName: 'Türkiye',
  ),
  // 4. Paris - Eyfel Kulesi
  SourceMemory(
    id: 'mem4',
    title: 'Işıklar Şehri ve Demir Leydi',
    note:
        'Avrupa maceramın kalbi Paris\'te atıyor. Eyfel Kulesi\'nin altında Seine nehri kıyısında yürümek, akşam saatlerinde kulenin parıldamaya başlamasını izlemek tam anlamıyla büyüleyiciydi.',
    date: DateTime(2023, 6, 2, 20, 0),
    poiName: 'Eyfel Kulesi',
    poiLat: 48.8584,
    poiLon: 2.2945,
    placeId: 'par_1',
    placeName: 'Paris',
    countryId: 'FR',
    countryName: 'Fransa',
  ),
  // 5. Rome - Colosseum
  SourceMemory(
    id: 'mem5',
    title: 'Gladyatörlerin Arenasında',
    note:
        'Antik Roma\'nın kalbi Kolezyum! O devasa taş blokların arasında yürürken binlerce yıl öncesinin tezahüratlarını duyar gibi oldum. İtalya maceram efsanevi bir başlangıç yaptı.',
    date: DateTime(2023, 6, 8, 9, 45),
    poiName: 'Kolezyum',
    poiLat: 41.8902,
    poiLon: 12.4922,
    placeId: 'rom_1',
    placeName: 'Roma',
    countryId: 'IT',
    countryName: 'İtalya',
  ),
  // 6. Rome - Trevi
  SourceMemory(
    id: 'mem6',
    title: 'Aşk Çeşmesi\'nde Bir Dilek',
    note:
        'Roma sokaklarında kaybolduktan sonra aniden karşıma çıkan Trevi Çeşmesi... İnanışa uyup omzumun üzerinden bozuk paramı suya attım. Kim bilir, belki bir gün Roma\'ya tekrar yolum düşer.',
    date: DateTime(2023, 6, 9, 16, 30),
    poiName: 'Trevi Çeşmesi',
    poiLat: 41.9009,
    poiLon: 12.4833,
    placeId: 'rom_1',
    placeName: 'Roma',
    countryId: 'IT',
    countryName: 'İtalya',
  ),
  // 7. Kyoto - Fushimi Inari
  SourceMemory(
    id: 'mem7',
    title: 'Kızıl Torii Kapıları Arasında',
    note:
        'Binlerce kırmızı torii kapısının altından geçerek Inari Dağı\'na tırmanmak... Japonya\'nın o sessiz, saygılı ve spiritüel atmosferi ruhuma işledi. Unutulmaz bir kapanış durağı.',
    date: DateTime(2023, 6, 18, 7, 0),
    poiName: 'Fushimi Inari Tapınağı',
    poiLat: 34.9671,
    poiLon: 135.7727,
    placeId: 'kyo_1',
    placeName: 'Kyoto',
    countryId: 'JP',
    countryName: 'Japonya',
  ),
];

final mockPhotosByMemory = <String, List<SourcePhoto>>{
  'mem1': [
    SourcePhoto(
      id: 'p1',
      memoryId: 'mem1',
      localPath: '/tmp/mock_travel_book/ayasofya.jpg',
      createdAt: DateTime(2023, 5, 12, 10, 45),
    ),
  ],
  'mem2': [
    SourcePhoto(
      id: 'p2',
      memoryId: 'mem2',
      localPath: '/tmp/mock_travel_book/topkapi.jpg',
      createdAt: DateTime(2023, 5, 13, 14, 20),
    ),
  ],
  'mem3': [
    SourcePhoto(
      id: 'p3',
      memoryId: 'mem3',
      localPath: '/tmp/mock_travel_book/mevlana.jpg',
      createdAt: DateTime(2023, 5, 18, 11, 30),
    ),
  ],
  'mem4': [
    SourcePhoto(
      id: 'p4',
      memoryId: 'mem4',
      localPath: '/tmp/mock_travel_book/eyfel.jpg',
      createdAt: DateTime(2023, 6, 2, 20, 15),
    ),
  ],
  'mem5': [
    SourcePhoto(
      id: 'p5',
      memoryId: 'mem5',
      localPath: '/tmp/mock_travel_book/kolezyum.jpg',
      createdAt: DateTime(2023, 6, 8, 10, 0),
    ),
  ],
  'mem6': [
    SourcePhoto(
      id: 'p6',
      memoryId: 'mem6',
      localPath: '/tmp/mock_travel_book/trevi.jpg',
      createdAt: DateTime(2023, 6, 9, 16, 45),
    ),
  ],
  'mem7': [
    SourcePhoto(
      id: 'p7',
      memoryId: 'mem7',
      localPath: '/tmp/mock_travel_book/fushimi.jpg',
      createdAt: DateTime(2023, 6, 18, 7, 30),
    ),
  ],
};
