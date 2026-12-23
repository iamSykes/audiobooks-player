#include "media_controls.h"

#include <systemmediatransportcontrolsinterop.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.h>
#include <winrt/Windows.Storage.Streams.h>
#include <winrt/Windows.Storage.h>

#include <chrono>

using winrt::Windows::Foundation::TimeSpan;
using winrt::Windows::Media::MediaPlaybackStatus;
using winrt::Windows::Media::MediaPlaybackType;
using winrt::Windows::Media::SystemMediaTransportControls;
using winrt::Windows::Media::SystemMediaTransportControlsButton;
using winrt::Windows::Media::SystemMediaTransportControlsTimelineProperties;
using winrt::Windows::Storage::StorageFile;
using winrt::Windows::Storage::Streams::RandomAccessStreamReference;

namespace {

TimeSpan Seconds(double seconds) {
  return std::chrono::duration_cast<TimeSpan>(
      std::chrono::duration<double>(seconds > 0 ? seconds : 0));
}

// |latest| is the cover wanted by the time the file has been opened.
winrt::fire_and_forget ShowCover(SystemMediaTransportControls controls,
                                 std::wstring path,
                                 std::shared_ptr<std::wstring> latest) {
  try {
    auto file = co_await StorageFile::GetFileFromPathAsync(path);
    if (*latest != path) co_return;
    auto updater = controls.DisplayUpdater();
    updater.Thumbnail(RandomAccessStreamReference::CreateFromFile(file));
    updater.Update();
  } catch (const winrt::hresult_error&) {
    // Shown without a cover.
  }
}

}  // namespace

struct MediaControls::Impl {
  SystemMediaTransportControls controls{nullptr};
  winrt::event_token pressed;
  winrt::event_token moved;
  std::shared_ptr<std::wstring> cover = std::make_shared<std::wstring>();
};

MediaControls::MediaControls(HWND window, UINT message)
    : impl_(std::make_unique<Impl>()) {
  try {
    auto interop =
        winrt::get_activation_factory<SystemMediaTransportControls,
                                      ISystemMediaTransportControlsInterop>();
    SystemMediaTransportControls controls{nullptr};
    winrt::check_hresult(interop->GetForWindow(
        window, winrt::guid_of<SystemMediaTransportControls>(),
        winrt::put_abi(controls)));
    controls.IsEnabled(false);
    controls.IsPlayEnabled(true);
    controls.IsPauseEnabled(true);
    controls.IsNextEnabled(true);
    controls.IsPreviousEnabled(true);
    impl_->pressed = controls.ButtonPressed(
        [window, message](const auto&, const auto& args) {
          MediaButton button;
          switch (args.Button()) {
            case SystemMediaTransportControlsButton::Play:
              button = MediaButton::kPlay;
              break;
            case SystemMediaTransportControlsButton::Pause:
              button = MediaButton::kPause;
              break;
            case SystemMediaTransportControlsButton::Next:
              button = MediaButton::kNext;
              break;
            case SystemMediaTransportControlsButton::Previous:
              button = MediaButton::kPrevious;
              break;
            default:
              return;
          }
          PostMessage(window, message, static_cast<WPARAM>(button), 0);
        });
    impl_->moved = controls.PlaybackPositionChangeRequested(
        [window, message](const auto&, const auto& args) {
          auto to = std::chrono::duration_cast<std::chrono::milliseconds>(
              args.RequestedPlaybackPosition());
          PostMessage(window, message, static_cast<WPARAM>(MediaButton::kSeek),
                      static_cast<LPARAM>(to.count()));
        });
    impl_->controls = controls;
  } catch (const winrt::hresult_error&) {
    // The app works without it.
  }
}

MediaControls::~MediaControls() {
  if (!impl_->controls) return;
  try {
    impl_->controls.ButtonPressed(impl_->pressed);
    impl_->controls.PlaybackPositionChangeRequested(impl_->moved);
    *impl_->cover = L"";
    impl_->controls.IsEnabled(false);
  } catch (const winrt::hresult_error&) {
  }
}

void MediaControls::Update(const MediaInfo& info) {
  auto& controls = impl_->controls;
  if (!controls) return;
  try {
    controls.IsEnabled(true);
    controls.PlaybackStatus(info.playing ? MediaPlaybackStatus::Playing
                                         : MediaPlaybackStatus::Paused);
    auto updater = controls.DisplayUpdater();
    updater.Type(MediaPlaybackType::Music);
    auto music = updater.MusicProperties();
    music.Title(info.title);
    music.Artist(info.author);
    music.AlbumTitle(info.chapter);
    bool new_cover = *impl_->cover != info.cover;
    if (new_cover) {
      *impl_->cover = info.cover;
      updater.Thumbnail(nullptr);
    }
    updater.Update();
    if (new_cover && !info.cover.empty()) {
      ShowCover(controls, info.cover, impl_->cover);
    }

    SystemMediaTransportControlsTimelineProperties timeline;
    timeline.StartTime(Seconds(0));
    timeline.MinSeekTime(Seconds(0));
    timeline.Position(Seconds(info.position));
    timeline.MaxSeekTime(Seconds(info.duration));
    timeline.EndTime(Seconds(info.duration));
    controls.UpdateTimelineProperties(timeline);
  } catch (const winrt::hresult_error&) {
  }
}

void MediaControls::Clear() {
  auto& controls = impl_->controls;
  if (!controls) return;
  try {
    *impl_->cover = L"";
    controls.DisplayUpdater().ClearAll();
    controls.DisplayUpdater().Update();
    controls.PlaybackStatus(MediaPlaybackStatus::Closed);
    controls.IsEnabled(false);
  } catch (const winrt::hresult_error&) {
  }
}
