package com.thpir.meditate_app

import com.ryanheise.audioservice.AudioServiceActivity

// AudioServiceActivity shares one cached Flutter engine with the media
// session's foreground service (audio_service), so the session keeps running
// when the activity is gone.
class MainActivity : AudioServiceActivity()
