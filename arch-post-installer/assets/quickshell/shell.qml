//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.Pipewire

ShellRoot {
    id: root

    SystemStats {
        id: systemStats
    }

    MediaManager {
        id: mprisManager
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Variants {
        model: DesktopSettings.panelInstances

        delegate: Bar {
            screenData: modelData.screen
            panelData: modelData.panel
            panelPosition: modelData.position
            stackIndex: modelData.stackIndex
            stackOffset: modelData.stackOffset
            mediaManager: mprisManager
            stats: systemStats
        }
    }

    KeybindsPopup {}
    NotificationManager {}
    Osd {}
}
