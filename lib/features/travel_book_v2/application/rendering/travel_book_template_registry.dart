import '../../domain/travel_book_types.dart';

/// Single explicit registry for the persisted V1 template identifiers.
/// Rendering stays behavior-compatible: every current enum value is mapped.
class TravelBookTemplateRegistry {
  static const TravelBookTemplateRegistry current =
      TravelBookTemplateRegistry();

  const TravelBookTemplateRegistry();

  Set<TravelBookTemplateId> get supported =>
      Set<TravelBookTemplateId>.unmodifiable(TravelBookTemplateId.values);

  TravelBookTemplateId validate(TravelBookTemplateId template) {
    if (!supported.contains(template)) {
      throw UnsupportedError('Unsupported Travel Book template: $template');
    }
    return template;
  }
}
