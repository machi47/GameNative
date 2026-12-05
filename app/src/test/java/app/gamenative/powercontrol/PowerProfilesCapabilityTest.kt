package app.gamenative.powercontrol

import app.gamenative.powercontrol.profiles.CpuGovernor
import app.gamenative.powercontrol.profiles.PerformancePreset
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PowerProfilesCapabilityTest {
    private val defaultProfile = PowerProfile(
        enablePowerControl = true,
        adaptiveFpsCapEnabled = false,
        enableAutoTuning = true,
        enablePerClusterTuning = true,
        name = PerformancePreset.BALANCED.displayName,
        governor = CpuGovernor.SCHEDUTIL,
        minCpuFreq = 0L,
        maxCpuFreq = 4L,
        minGpuPowerLevel = 0,
        maxGpuPowerLevel = 4,
        minBusLevel = 0,
        maxBusLevel = 4,
    )

    @Test
    fun samsungLevelsWithoutGovernorsProduceThreePresets() {
        val profiles = PowerProfiles.getDefaultProfiles(
            emptyList(), (0L..4L).toList(), 4,
            governorlessLevels = true,
            driverDefaultProfile = defaultProfile,
        )
        assertEquals(listOf("Power Save", "Balanced", "Performance"), profiles.map { it.name })
        assertEquals(listOf(0L to 2L, 0L to 4L, 2L to 4L), profiles.map { it.minCpuFreq to it.maxCpuFreq })
        assertEquals(listOf(0 to 2, 0 to 4, 2 to 4), profiles.map { it.minGpuPowerLevel to it.maxGpuPowerLevel })
        assertTrue(profiles.all { it.minBusLevel == 0 && it.maxBusLevel == 4 })
        assertTrue(profiles.all { !it.enableAutoTuning && !it.enablePerClusterTuning })
        assertTrue(profiles.all { it.governor == CpuGovernor.SCHEDUTIL })
        assertTrue(defaultProfile.enableAutoTuning)
    }

    @Test
    fun noCapabilitiesAndNoGovernorDoNotInventPresets() {
        assertTrue(PowerProfiles.getDefaultProfiles(emptyList(), emptyList(), 0).isEmpty())
        assertTrue(PowerProfiles.getDefaultProfiles(
            emptyList(), (0L..4L).toList(), 4,
            driverDefaultProfile = defaultProfile,
        ).isEmpty())
    }

    @Test
    fun levelsAreNormalizedAndUnsupportedGpuIsNotRequested() {
        val profiles = PowerProfiles.getDefaultProfiles(
            emptyList(), listOf(4L, 0L, 2L, 2L), 0,
            governorlessLevels = true,
            driverDefaultProfile = defaultProfile,
        )
        assertEquals(3, profiles.size)
        assertTrue(profiles.all { it.minCpuFreq in listOf(0L, 2L, 4L) && it.minCpuFreq <= it.maxCpuFreq })
        assertTrue(profiles.all { it.minGpuPowerLevel == 0 && it.maxGpuPowerLevel == 0 })
        assertTrue(PowerProfiles.getDefaultProfiles(
            emptyList(), listOf(0L), 0,
            governorlessLevels = true,
            driverDefaultProfile = defaultProfile,
        ).isEmpty())
    }

    @Test
    fun existingLinuxGovernorBasedPresetsAreUnchanged() {
        val profiles = PowerProfiles.getDefaultProfiles(
            listOf("powersave", "schedutil", "performance"),
            listOf(384000L, 576000L, 768000L, 960000L, 1200000L),
            8,
            driverDefaultProfile = defaultProfile,
        )
        assertEquals(listOf("Power Save", "Balanced", "Performance"), profiles.map { it.name })
        assertEquals(listOf(CpuGovernor.POWERSAVE, CpuGovernor.SCHEDUTIL, CpuGovernor.PERFORMANCE),
            profiles.map { it.governor })
        assertEquals(listOf(384000L to 576000L, 768000L to 1200000L, 960000L to 1200000L),
            profiles.map { it.minCpuFreq to it.maxCpuFreq })
        assertEquals(listOf(0 to 2, 4 to 8, 6 to 8), profiles.map { it.minGpuPowerLevel to it.maxGpuPowerLevel })
        assertFalse(profiles.any { it.enableAutoTuning })
    }
}
