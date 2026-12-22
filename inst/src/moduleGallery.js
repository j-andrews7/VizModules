// The module gallery (moduleGalleryApp()): navbar links, and cards that open tabs.
(function() {
  // navbarPage() has no slot for right-aligned items, so they are rendered
  // hidden in the page header and moved into the navbar once it exists.
  $(function() {
    $(".vizmodules-gallery-extras > ul").appendTo(
      $(".vizmodules-gallery .navbar .navbar-collapse, .vizmodules-gallery .navbar .container-fluid").last()
    );
  });

  // A card opens its module by clicking that module's own navbar link.
  $(document).on("click", ".vizmodules-gallery [data-gallery-tab]", function() {
    var tab = this.getAttribute("data-gallery-tab");
    $(".vizmodules-gallery .navbar a[data-toggle='tab']").filter(function() {
      return this.getAttribute("data-value") === tab;
    }).trigger("click");
    window.scrollTo(0, 0);
  });
})();
