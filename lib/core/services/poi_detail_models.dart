/// Presentation detail model shared by the VNext local/Wikimedia detail path.
/// The historical name is preserved at API boundaries, but it no longer
/// implies any remote place-discovery request.
class TripPoiDetail {
  final String xid;
  final String? name;
  final String? description;
  final String? imageUrl;
  final String? address;
  final String? wikiUrl;
  final String? wikiTitle;
  final String? wikidataId;
  final String? otmUrl;

  const TripPoiDetail({
    required this.xid,
    this.name,
    this.description,
    this.imageUrl,
    this.address,
    this.wikiUrl,
    this.wikiTitle,
    this.wikidataId,
    this.otmUrl,
  });

  TripPoiDetail copyWith({
    String? xid,
    String? name,
    String? description,
    String? imageUrl,
    String? address,
    String? wikiUrl,
    String? wikiTitle,
    String? wikidataId,
    String? otmUrl,
  }) => TripPoiDetail(
    xid: xid ?? this.xid,
    name: name ?? this.name,
    description: description ?? this.description,
    imageUrl: imageUrl ?? this.imageUrl,
    address: address ?? this.address,
    wikiUrl: wikiUrl ?? this.wikiUrl,
    wikiTitle: wikiTitle ?? this.wikiTitle,
    wikidataId: wikidataId ?? this.wikidataId,
    otmUrl: otmUrl ?? this.otmUrl,
  );
}
