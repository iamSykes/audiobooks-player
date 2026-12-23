#ifndef RUNNER_MEDIA_CONTROLS_H_
#define RUNNER_MEDIA_CONTROLS_H_

#include <windows.h>

#include <memory>
#include <string>

enum class MediaButton { kPlay, kPause, kNext, kPrevious, kSeek };

struct MediaInfo {
  std::wstring title;
  std::wstring author;
  std::wstring chapter;
  // Path of an image file, or empty.
  std::wstring cover;
  bool playing = false;
  double position = 0;
  double duration = 0;
};

// The media keys and the media overlay of Windows. Does nothing if Windows
// does not offer them.
class MediaControls {
 public:
  // Buttons arrive on another thread, so they are passed on by posting
  // |message| to |window|, with the MediaButton as WPARAM. For kSeek, LPARAM
  // is the new position in milliseconds.
  MediaControls(HWND window, UINT message);
  ~MediaControls();

  void Update(const MediaInfo& info);
  void Clear();

 private:
  struct Impl;
  std::unique_ptr<Impl> impl_;
};

#endif  // RUNNER_MEDIA_CONTROLS_H_
