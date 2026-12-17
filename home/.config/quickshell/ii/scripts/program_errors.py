"""What went wrong and what to do about it, instead of the text of a program. Shared by the scripts of the settings.

explain(program, output, errno, failed) → { text, args }   a key for Translation.tr, the page puts the arguments into %1, %2
of_exception(e, program, failed)        → { text, args }   the same for an exception of Python. With a program: it could not run
details(output or exception)            → str              all that is known, for the "details" of an event. Only the journal gets it

The programs have to run with LC_ALL=C. `failed` is the sentence for an error that is not known here, for example FAILED_IMAGE:
the text of the program itself never gets into the result. The texts below were compared with what the programs print.
"""
import errno as codes
import re
import subprocess
import traceback

LONGEST = 4000

FULL = "There is not enough space on the disk. Free some space, then try again."
READ_ONLY = "The disk is read-only now. Restart the computer, then try again."
BROKEN_DISK = "The disk has an error. Make a copy of your important files, then examine the disk."
NO_PERMISSION = "You do not have permission to change these files. Make sure that they belong to you."
IN_USE = "Something uses these files now. Close the apps that can use them, then try again."
GONE = "It does not exist any more"
NO_NETWORK = "There is no connection to the server. Make sure that the internet connection works, then try again."
SILENT = "%1 does not respond. Try again later."
NOT_FOUND = "Cannot find %1. Install it, then try again."
CANNOT_START = "Cannot start %1. Install it again, then try again."
AT_WORK = "%1 is already at work. Wait until it finishes, then try again."

PACMAN_BUSY = "Another program installs or deletes packages now. Wait until it finishes, then try again."
NEEDED = "Other packages need it: %1"
BAD_LIST = "The list of installed packages is damaged. Enter “pacman -Dk” in a terminal to examine it."
OLD_LIST = "The list of installed packages has an old format. Enter “sudo pacman-db-upgrade” in a terminal, then try again."
BAD_SIGNATURE = "A package or its signature is damaged. Update the system, then try again."

DOCKER_STOPPED = "Docker does not respond. Start it, then try again."
DOCKER_CLOSED = "You do not have access to Docker. Add your account to the “docker” group, then sign out and sign in again."
IMAGE_USED = "A container uses this image. Delete the container first."
IMAGE_PARENT = "Other images are made from this image. Delete them first."
IMAGE_NAMES = "The image has other names now. Look at the list again."
VOLUME_USED = "A container uses this volume. Delete the container first."
CONTAINER_RUNS = "The container is running. Stop it, then try again."

APPS_NEED = "Other apps need it: %1"
NO_TRASH = "The trash does not work on this disk. Delete the file in the file manager."

NO_AGENT = "The window for the password is not available now. Try again in a minute."
REFUSED = "The system did not accept the password. Try again."
CANCELED = "Canceled"

FAILED = "Cannot complete the action. The details are in the journal."
FAILED_FILES = "Cannot delete the files. The details are in the journal."
FAILED_CACHE = "Cannot clean the cache. The details are in the journal."
FAILED_IMAGE = "Docker did not delete the image. The details are in the journal."
FAILED_VOLUME = "Docker did not delete the volume. The details are in the journal."
FAILED_CONTAINER = "Docker did not delete the container. The details are in the journal."
FAILED_DOCKER_LIST = "Docker did not show its images and volumes. The details are in the journal."
FAILED_PACKAGES = "Cannot delete the packages. The details are in the journal."
FAILED_PACKAGE_LIST = "Cannot read the list of packages. The details are in the journal."
FAILED_FLATPAK_LIST = "Cannot read the list of Flatpak apps. The details are in the journal."

NAMES = {"docker": "Docker", "flatpak": "Flatpak"}

SYSTEM = {codes.ENOSPC: FULL, codes.EDQUOT: FULL, codes.EROFS: READ_ONLY, codes.EIO: BROKEN_DISK, codes.EACCES: NO_PERMISSION, codes.EPERM: NO_PERMISSION,
          codes.EBUSY: IN_USE, codes.ETXTBSY: IN_USE, codes.ENOTEMPTY: IN_USE, codes.ENOENT: GONE, codes.ENETUNREACH: NO_NETWORK, codes.EHOSTUNREACH: NO_NETWORK}

# The first one that fits. A pattern looks at the lines of an error, in any case of letters
OWN = {
    "docker": [
        (r"permission denied while trying to connect", DOCKER_CLOSED),
        (r"cannot connect to the docker daemon|failed to connect to the docker api|error during connect", DOCKER_STOPPED),
        (r"has dependent child images", IMAGE_PARENT),
        (r"referenced in multiple repositories", IMAGE_NAMES),
        (r"image is being used by|conflict: .*container \S+ is using", IMAGE_USED),
        (r"volume is in use", VOLUME_USED),
        (r"container is running|stop the container before removing", CONTAINER_RUNS),
        (r"already in progress|prune operation is already running", AT_WORK),
        (r"no such (volume|image|container)", GONE),
    ],
    "pacman": [
        # With the reason or without it. For another reason, such as a disk that is read-only, no other program is at work
        (r"could not lock database: file exists|\A(?![\s\S]*could not lock database:)[\s\S]*unable to lock database", PACMAN_BUSY),
        (r"partition .* too full", FULL),
        (r"database is incorrect version", OLD_LIST),
        (r"pgp signature|required signature|signature from .* is|invalid or corrupted package|failed to commit transaction \(invalid or corrupted", BAD_SIGNATURE),
        (r"invalid or corrupted database|could not open database|could not find database|failed to initialize alpm library", BAD_LIST),
        (r"target not found", GONE),
        (r"failed retrieving file|failed to synchronize|failed to retrieve some files", NO_NETWORK),
    ],
    "flatpak": [
        (r"not enough disk space", FULL),
        (r"no installed refs found|\bnot installed\b", GONE),
        (r"while fetching", NO_NETWORK),
    ],
    "gio": [
        (r"unable to find or create trash directory|trashing on system internal mounts|trash not supported", NO_TRASH),
        (r"(?m:^(?!.*unable to create).*no such file or directory)", GONE),  # Not of the trash itself
    ],
    "npm": [(r"npm error network", NO_NETWORK)],
    "uv": [(r"when waiting for lock", AT_WORK)],
    "pkexec": [
        (r"no authentication agent|authentication agent:", NO_AGENT),
        (r"request dismissed", CANCELED),
        (r"not authorized", REFUSED),
    ],
}
COMMON = [
    (r"no space left on device|\benospc\b|disk quota exceeded|not enough free disk space", FULL),
    (r"read-only file system|\berofs\b", READ_ONLY),
    (r"input/output error", BROKEN_DISK),
    (r"unable to connect to (?!(the )?(system|session) bus)|could(n't| not) (resolve|connect to)|failed to connect to|name or service not known|temporary failure in name resolution|no such host|network is unreachable"
     r"|no route to host|connection (refused|timed out|reset)|operation timed out|i/o timeout|\b(enotfound|econn\w+|etimedout|eai_again|eai_fail|err_socket_timeout)\b", NO_NETWORK),
    (r"device or resource busy|text file busy|directory not empty|\bebusy\b|\benotempty\b", IN_USE),
]
# These work on files of the user. For what runs as root "they belong to you" would be wrong
OF_USER = ("uv", "npm", "pnpm", "bun", "go", "flatpak", "gio", "du", "find")
# If one of these waits too long, it waits for a server. Docker and pkexec wait for something on this computer
OF_NETWORK = ("flatpak", "npm", "pnpm", "bun", "uv", "yay", "checkupdates", "curl")


def message(text, *args):
    return {"text": text, "args": list(args)}


def few(names):
    names = list(dict.fromkeys(names))
    return ", ".join(names[:5]) + (f" +{len(names) - 5}" if len(names) > 5 else "")


def explain(program, output="", errno=None, failed=FAILED):
    program = str(program or "").rpartition("/")[2]
    name, output = NAMES.get(program, program), output if isinstance(output, str) else ""
    needing = program == "pacman" and re.findall(r"breaks dependency '[^']*' required by (\S+)", output)
    if needing:
        return message(NEEDED, few(needing))
    needing = program == "flatpak" and re.search(r"it is needed for: (.+)", output)
    if needing:
        return message(APPS_NEED, few(re.split(r",?\s+", needing[1].strip())))
    for pattern, text in [*OWN.get(program, ()), *COMMON]:
        if re.search(pattern, output, re.I):
            return message(text, name) if "%1" in text else message(text)
    if program in OF_USER and re.search(r"permission denied|operation not permitted|\beacces\b|\beperm\b", output, re.I):
        return message(NO_PERMISSION)
    if program in OF_NETWORK and re.search(r"\btime(d ?|-)?out\b", output, re.I):
        return message(NO_NETWORK)
    if errno == codes.ETIMEDOUT:
        return message(SILENT, name) if name else message(NO_NETWORK)
    return message(SYSTEM.get(errno, failed))


def of_exception(e, program=None, failed=FAILED):
    if isinstance(e, subprocess.TimeoutExpired):
        return explain(program or e.cmd[0], errno=codes.ETIMEDOUT, failed=failed)
    number = e.errno if isinstance(e, OSError) else None
    if program and number in (codes.ENOENT, codes.EACCES, codes.ENOEXEC):  # Of the program itself, not of files
        name = str(program).rpartition("/")[2]
        return message(NOT_FOUND if number == codes.ENOENT else CANNOT_START, NAMES.get(name, name))
    return explain(program, errno=number, failed=failed)


def details(what):
    if isinstance(what, BaseException):
        what = "".join(traceback.format_exception(what))
    return str(what or "").strip()[-LONGEST:]
