%global debug_package %{nil}
%undefine _debugsource_packages

Name:           ffmpeg-master-custom
Version:        8.0
Release:        2%{?dist}
Summary:        Custom FFmpeg build installed under /opt/ffmpeg-master-custom

License:        GPLv3+ and LGPLv2+
URL:            https://ffmpeg.org/
Source0:        %{name}.tar.gz
BuildArch:      x86_64

%description
Prebuilt FFmpeg with broad codec support (including whisper) installed in
/opt/ffmpeg-master-custom for isolated use.

%prep
%setup -q -n ffmpeg-master-custom

%build
# Prebuilt binaries; nothing to build here.

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}/opt
cp -a %{_builddir}/ffmpeg-master-custom %{buildroot}/opt/

# Bundle dependent libs so the package is self-contained across hosts.
mkdir -p %{buildroot}/opt/ffmpeg-master-custom/lib %{buildroot}/opt/ffmpeg-master-custom/lib/pkgconfig
for libpath in \
    /usr/local/lib64/libwhisper.so* \
    /usr/local/lib64/libggml*.so* \
    /usr/lib64/liblensfun.so* \
    /usr/local/lib64/liblensfun.so* ; do
    if [ -e "$libpath" ]; then
        cp -a "$libpath" %{buildroot}/opt/ffmpeg-master-custom/lib/
    fi
done
# pkg-config files for bundled libs
for pc in /usr/local/lib/pkgconfig/whisper.pc /usr/local/lib64/pkgconfig/lensfun.pc; do
    if [ -e "$pc" ]; then
        cp -a "$pc" %{buildroot}/opt/ffmpeg-master-custom/lib/pkgconfig/
    fi
done

mkdir -p %{buildroot}/etc/ld.so.conf.d
cat > %{buildroot}/etc/ld.so.conf.d/ffmpeg-master-custom.conf <<'EOC'
/opt/ffmpeg-master-custom/lib
EOC

%post
/sbin/ldconfig

%postun
/sbin/ldconfig

%files
/opt/ffmpeg-master-custom
/etc/ld.so.conf.d/ffmpeg-master-custom.conf

%changelog
* Fri Dec 26 2025 Comrade <you@example.com> - 8.0-2
- Bundle libwhisper, libggml, lensfun to make the package fully self-contained
