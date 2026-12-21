{ pkgs, ... }:
let
  mesaEgl = "${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json";
  fixSlicer = pkg: bin: pkgs.symlinkJoin {
    name = "${bin}-fixed";
    paths = [ pkg ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    # 3D view is blank on NVIDIA GLX/EGL and zink can't make a swapchain under niri; llvmpipe works.
    postBuild = ''
      wrapProgram $out/bin/${bin} \
        --set GDK_BACKEND x11 \
        --set __GLX_VENDOR_LIBRARY_NAME mesa \
        --set __EGL_VENDOR_LIBRARY_FILENAMES ${mesaEgl} \
        --set LIBGL_ALWAYS_SOFTWARE 1 \
        --set GALLIUM_DRIVER llvmpipe \
        --set WEBKIT_DISABLE_DMABUF_RENDERER 1
    '';
  };
in {
  environment.systemPackages = [
    (fixSlicer pkgs.bambu-studio "bambu-studio")
    (fixSlicer pkgs.orca-slicer "orca-slicer")
  ];
}
