// نسخة مخصّصة من bootstrap لتحميل CanvasKit من ملفات المشروع المحلية
// بدل CDN الخارجي (www.gstatic.com) حتى يعمل التطبيق على أي شبكة.
{{flutter_js}}
{{flutter_build_config}}
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: 'canvaskit',
  },
});
