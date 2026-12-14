package com.dksoft.rallymanager;

import android.app.Activity;
import android.content.Intent;
import android.util.Log;

import com.google.android.play.core.appupdate.AppUpdateInfo;
import com.google.android.play.core.appupdate.AppUpdateManager;
import com.google.android.play.core.appupdate.AppUpdateManagerFactory;
import com.google.android.play.core.appupdate.AppUpdateOptions;
import com.google.android.play.core.install.model.AppUpdateType;
import com.google.android.play.core.install.model.UpdateAvailability;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

public class RallyInAppUpdatePlugin extends GodotPlugin {

    private static final String TAG = "RallyInAppUpdate";
    private static final int UPDATE_REQUEST_CODE = 7401;

    private static final SignalInfo SIG_UPDATE_CHECKED = new SignalInfo(
        "update_checked",
        Boolean.class,
        Integer.class,
        Boolean.class,
        String.class
    );
    private static final SignalInfo SIG_UPDATE_FLOW_RESULT = new SignalInfo(
        "update_flow_result",
        Integer.class,
        String.class
    );

    private AppUpdateManager appUpdateManager = null;
    private AppUpdateInfo latestUpdateInfo = null;

    public RallyInAppUpdatePlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "RallyInAppUpdate";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(SIG_UPDATE_CHECKED);
        signals.add(SIG_UPDATE_FLOW_RESULT);
        return signals;
    }

    private AppUpdateManager ensureManager() {
        Activity act = getActivity();
        if (act == null) {
            return null;
        }
        if (appUpdateManager == null) {
            appUpdateManager = AppUpdateManagerFactory.create(act);
        }
        return appUpdateManager;
    }

    @UsedByGodot
    public void checkForUpdate() {
        final Activity act = getActivity();
        final AppUpdateManager mgr = ensureManager();
        if (act == null || mgr == null) {
            emitSignal(SIG_UPDATE_CHECKED, false, 0, false, "activity unavailable");
            return;
        }
        mgr.getAppUpdateInfo().addOnSuccessListener(info -> {
            latestUpdateInfo = info;
            int avail = info.updateAvailability();
            if (avail == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS) {
                try {
                    mgr.startUpdateFlowForResult(
                        info,
                        act,
                        AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).build(),
                        UPDATE_REQUEST_CODE
                    );
                } catch (Exception e) {
                    Log.w(TAG, "Failed to resume immediate update", e);
                }
                emitSignal(SIG_UPDATE_CHECKED, true, info.availableVersionCode(), true, "resuming");
                return;
            }
            boolean isAvail = (avail == UpdateAvailability.UPDATE_AVAILABLE);
            boolean immediateAllowed = info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE);
            emitSignal(SIG_UPDATE_CHECKED, isAvail, info.availableVersionCode(), immediateAllowed, "");
        }).addOnFailureListener(exc -> {
            String msg = (exc.getMessage() != null) ? exc.getMessage() : "check failed";
            Log.w(TAG, "checkForUpdate failed: " + msg);
            emitSignal(SIG_UPDATE_CHECKED, false, 0, false, msg);
        });
    }

    @UsedByGodot
    public void startImmediateUpdate() {
        final Activity act = getActivity();
        final AppUpdateManager mgr = ensureManager();
        final AppUpdateInfo info = latestUpdateInfo;
        if (act == null || mgr == null || info == null) {
            emitSignal(SIG_UPDATE_FLOW_RESULT, -100, "업데이트 정보가 준비되지 않았습니다.");
            return;
        }
        act.runOnUiThread(() -> {
            try {
                mgr.startUpdateFlowForResult(
                    info,
                    act,
                    AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).build(),
                    UPDATE_REQUEST_CODE
                );
            } catch (Exception e) {
                Log.e(TAG, "startImmediateUpdate failed", e);
                String msg = (e.getMessage() != null) ? e.getMessage() : "업데이트 시작 실패";
                emitSignal(SIG_UPDATE_FLOW_RESULT, -101, msg);
            }
        });
    }

    @Override
    public void onMainResume() {
        super.onMainResume();
        final Activity act = getActivity();
        final AppUpdateManager mgr = appUpdateManager;
        if (act == null || mgr == null) {
            return;
        }
        mgr.getAppUpdateInfo().addOnSuccessListener(info -> {
            if (info.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS) {
                try {
                    mgr.startUpdateFlowForResult(
                        info,
                        act,
                        AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).build(),
                        UPDATE_REQUEST_CODE
                    );
                } catch (Exception e) {
                    Log.w(TAG, "onMainResume resume update failed", e);
                }
            }
        });
    }

    @Override
    public void onMainActivityResult(int requestCode, int resultCode, Intent data) {
        super.onMainActivityResult(requestCode, resultCode, data);
        if (requestCode == UPDATE_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK) {
                emitSignal(SIG_UPDATE_FLOW_RESULT, Activity.RESULT_OK, "업데이트 설치 완료");
            } else if (resultCode == Activity.RESULT_CANCELED) {
                emitSignal(SIG_UPDATE_FLOW_RESULT, Activity.RESULT_CANCELED, "업데이트가 취소되었습니다.");
            } else {
                emitSignal(SIG_UPDATE_FLOW_RESULT, resultCode, "업데이트 진행 중 오류가 발생했습니다. (코드 " + resultCode + ")");
            }
        }
    }
}
