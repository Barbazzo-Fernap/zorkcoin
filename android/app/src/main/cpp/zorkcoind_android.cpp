// Copyright (c) 2024 Zork Network Node developers
// Android-specific daemon entry point

#ifdef __ANDROID__

#include <config/bitcoin-config.h>
#include <chainparams.h>
#include <clientversion.h>
#include <compat.h>
#include <init.h>
#include <interfaces/chain.h>
#include <node/context.h>
#include <node/ui_interface.h>
#include <noui.h>
#include <shutdown.h>
#include <util/ref.h>
#include <util/strencodings.h>
#include <util/system.h>
#include <util/threadnames.h>
#include <util/translation.h>
#include <util/url.h>

#include "android_compat.h"

#include <functional>
#include <csignal>
#include <unistd.h>

const std::function<std::string(const char*)> G_TRANSLATION_FUN = nullptr;
UrlDecodeFn* const URL_DECODE = urlDecode;

static void WaitForShutdown(NodeContext& node)
{
    while (!ShutdownRequested())
    {
        UninterruptibleSleep(std::chrono::milliseconds{200});
    }
    Interrupt(node);
}

// Android-specific daemon entry point
int AppInitDaemon(int argc, char* argv[], const std::string& androidDataDir)
{
    NodeContext node;

    bool fRet = false;

    util::ThreadSetInternalName("init");

    // Setup arguments
    SetupServerArgs(node);
    ArgsManager& args = *Assert(node.args);
    std::string error;
    if (!args.ParseParameters(argc, argv, error)) {
        LOGE("Error parsing command line arguments: %s", error.c_str());
        return 1;
    }

    // Override data directory if Android-specific one is provided
    if (!androidDataDir.empty()) {
        args.ForceSetArg("-datadir", androidDataDir);
    }

    // Process help and version before taking care about datadir
    if (HelpRequested(args) || args.IsArgSet("-version")) {
        std::string strUsage = PACKAGE_NAME " version " + FormatFullVersion() + "\n";
        if (args.IsArgSet("-version")) {
            strUsage += FormatParagraph(LicenseInfo()) + "\n";
        } else {
            strUsage += "\nUsage:  zorkcoind [options]                     Start " PACKAGE_NAME "\n";
            strUsage += "\n" + args.GetHelpMessage();
        }
        LOGI("%s", strUsage.c_str());
        return 0;
    }

    util::Ref context{node};
    try
    {
        if (!CheckDataDirOption()) {
            LOGE("Specified data directory does not exist");
            return 1;
        }
        if (!args.ReadConfigFiles(error, true)) {
            LOGE("Error reading configuration file: %s", error.c_str());
            return 1;
        }
        // Check for chain settings (Params() calls are only valid after this clause)
        try {
            SelectParams(args.GetChainName());
        } catch (const std::exception& e) {
            LOGE("%s", e.what());
            return 1;
        }

        // Error out when loose non-argument tokens are encountered on command line
        for (int i = 1; i < argc; i++) {
            if (!IsSwitchChar(argv[i][0])) {
                LOGE("Command line contains unexpected token '%s'", argv[i]);
                return 1;
            }
        }

        if (!args.InitSettings(error)) {
            LOGE("%s", error.c_str());
            return 1;
        }

        // -server defaults to true for bitcoind
        args.SoftSetBoolArg("-server", true);
        // Set this early so that parameter interactions go to console
        InitLogging(args);
        InitParameterInteraction(args);
        if (!AppInitBasicSetup(args)) {
            LOGE("AppInitBasicSetup failed");
            return 1;
        }
        if (!AppInitParameterInteraction(args)) {
            LOGE("AppInitParameterInteraction failed");
            return 1;
        }
        if (!AppInitSanityChecks())
        {
            LOGE("AppInitSanityChecks failed");
            return 1;
        }
        
        // On Android, we don't daemonize - we're already running in a service
        // Lock data directory
        if (!AppInitLockDataDirectory())
        {
            LOGE("Failed to lock data directory");
            return 1;
        }
        fRet = AppInitInterfaces(node) && AppInitMain(context, node);
    }
    catch (const std::exception& e) {
        LOGE("Exception in AppInit: %s", e.what());
        PrintExceptionContinue(&e, "AppInit()");
    } catch (...) {
        LOGE("Unknown exception in AppInit");
        PrintExceptionContinue(nullptr, "AppInit()");
    }

    if (!fRet)
    {
        Interrupt(node);
    } else {
        WaitForShutdown(node);
    }
    Shutdown(node);

    return fRet ? 0 : 1;
}

#endif // __ANDROID__

