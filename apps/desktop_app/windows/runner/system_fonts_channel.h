#ifndef RUNNER_SYSTEM_FONTS_CHANNEL_H_
#define RUNNER_SYSTEM_FONTS_CHANNEL_H_

#include <flutter/binary_messenger.h>

// Registers the "app/system_fonts" method channel.
void RegisterSystemFontsChannel(flutter::BinaryMessenger* messenger);

#endif  // RUNNER_SYSTEM_FONTS_CHANNEL_H_