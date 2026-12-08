import '../../gallery/presentation/gallery_viewer_contract.dart';
import '../../gallery/presentation/gallery_viewer_screen.dart';

export '../../gallery/presentation/gallery_viewer_contract.dart';

/// Compatibility facade for older callers and tests.
///
/// Runtime navigation uses [GalleryViewerScreen] directly; there is only one
/// full-screen photo viewer implementation.
@Deprecated('Use GalleryViewerScreen and PhotoViewerRouteArgs.')
class PhotoViewerScreen extends GalleryViewerScreen {
  const PhotoViewerScreen({
    super.key,
    required List<PhotoViewerItem> photos,
    required int initialIndex,
  }) : super(
         photoId: '',
         externalPhotos: photos,
         initialExternalIndex: initialIndex,
       );
}
