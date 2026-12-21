#!/usr/bin/env bash
# Finds all desktop .svg and .ico icons and renders them as .png so wslg can
# use them, then updates the desktop files to point to the .png files.
# This script assumes there are no colons in any of the paths.
# TODO: Add support for converting /usr/share/icons as well.
set -e

# ANSI colour codes.
cr="\033[31m"
cg="\033[32m"
cy="\033[33m"
cb="\033[34m"
cx="\033[0m"

function log_info() {
	local prefix="${1}"
	local message="${2}"
	printf >&2 "%s${cg}> %s${cx}\n" \
		"${prefix}" \
		"${message}"
}

function log_done() {
	local prefix="${1}"
	local message="${2:-Done.}"
	printf >&2 "%s${cy}< %s${cx}\n" \
		"${prefix}" \
		"${message}"
}

function log_fatal() {
	local prefix="${1}"
	local message="${2}"
	printf >&2 "%s${cr}! %s${cx}\n" \
		"$(tr '>' '<' <<<"${prefix}")" \
		"${message}"
	exit 1
}

# Define function used to convert the images.
function convert_img() {
	local src="${1}"
	local force="${2}"
	local verbose="${3}"
	local prefix="${4}"
	local dst opts

	log_info "${prefix}" 'Converting file to png.'

	# Ensure the source img actually exists.
	if ! [ -f "${src}" ]; then
		log_done "${prefix}" 'Source file does not exist. Skipping.'
		return 0
	fi

	# Generate the new .png file name.
	dst="${src%.*}.png"

	# If a png file already exists, skip conversion.
	if [ -f "${dst}" ] && [ "${force}" != 'true' ]; then
		log_done "${prefix}" '.png file already exists. Skipping convert.'
		printf '%s' "${dst}"
		return 0
	fi

	opts=(
		-background transparent
		-define 'icon:auto-resize=16,24,32,64'
	)
	if [ "${verbose}" = 'true' ]; then
		opts+=( -verbose )
	fi

	convert 1>&2 "${opts[@]}" "${src}" "${dst}" \
	|| log_fatal "${prefix}" 'PNG conversion failed. Failing process.'

	printf '%s' "${dst}"
	log_done "${prefix}"
	return 0

}

function process_imgs() {
	local file="${1}"
	local src_type="${2}"
	local force="${3}"
	local verbose="${4}"
	local prefix="${5}>"
	local imgs=() src dst content

	log_info "${prefix}" "Processing ${src_type}s."

	# Find all image references in the file.
	mapfile -t imgs < <(grep -Eo "[^=,;:]+\.${src_type}" "${file}" || true)
	if [ "${#imgs[@]}" -eq 0 ]; then
		log_done "${prefix}" "No ${src_type} references found."
		return 0
	fi

	# Load the desktop file for editing.
	content="$(<"${file}")"

	# Process the image references.
	for src in "${imgs[@]}"; do
		log_info "${prefix}>" "Processing '${src}'."

		dst="$(convert_img "${src}" "${force}" "${verbose}" "${prefix}")"
		if [ -z "${dst}" ]; then
			log_done "${prefix}>" 'No converted path produced. Skipping replacement.'
			continue
		fi

		content="${content//"${src}"/"${dst}"}"

		log_done "${prefix}>"
	done

	log_info "${prefix}" 'Updating desktop file with replaced paths.'
	printf '%s' "${content}" >"${file}" \
	|| log_fatal "${prefix}" 'Desktop file update failed. Failing process.'

	log_done "${prefix}"
	return 0
}

function verify_png() {
	local dst="${1}"
	local force="${2}"
	local verbose="${3}"
	local prefix="${4}>"
	local src src_type

	# Subsequent arguments are treated as src types.
	shift 4

	log_info "${prefix}" "Checking '${dst}'."

	# Check that the icon exists.
	if [ -f "${dst}" ] && [ "${force}" != 'true' ]; then
		log_done "${prefix}" 'File exists. Done.'
		return 0
	fi

	for src_type in "${@}"; do

		# Regenerate a source file name from the png.
		src="${dst%.*}.${src_type}"

		# Re-transform the svg if possible.
		convert_img "${src}" "${force}" "${verbose}" "${prefix}"

	done

	log_done "${prefix}"
	return 0
}

function verify_pngs() {
	local file="${1}"
	local force="${2}"
	local verbose="${3}"
	local prefix="${4}>"
	local pngs=() png

	# Subsequent arguments are treated as src types.
	shift 4

	log_info "${prefix}" 'Verifying existing png references.'

	# See if there are any icon references present in the file.
	mapfile -t pngs < <(grep -Eo "[^=,;:]+\.png" "${file}" || true)
	if [ "${#pngs[@]}" -eq 0 ]; then
		log_done "${prefix}" 'No png references found. Skipping.'
		return 0
	fi

	# Verify that all the needed icons exist.
	for png in "${pngs[@]}"; do
		verify_png "${png}" "${force}" "${verbose}" "${prefix}" "${@}"
	done

	log_done "${prefix}"
	return 0
}

function process_file() {
	local file="${1}"
	local force="${2}"
	local verbose="${3}"
	local prefix="${4}>"
	local src_types=( svg ico )
	local src_type

	log_info "${prefix}" "Processing '${file}'."

	# Ensure file is writable.
	if ! [ -f "${file}" ] || ! [ -w "${file}" ]; then
		log_done "${prefix}" 'File not writable. Skipping.'
		return 0
	fi

	# Handle all expected image types.
	for src_type in "${src_types[@]}"; do
		process_imgs "${file}" "${src_type}" "${force}" "${verbose}" "${prefix}"
	done

	# Verify any png files haven't been deleted.
	verify_pngs "${file}" "${force}" "${verbose}" "${prefix}" "${src_types[@]}"

	log_done "${prefix}"
	return 0

}

function process_path() {
	local path="${1}"
	local force="${2}"
	local verbose="${3}"
	local prefix="${4}>"

	log_info "${prefix}" "Processing '${path}'."

	# Make sure we have permission to actually do anything to the folder.
	if ! [ -d "${path}" ] || ! [ -w "${path}" ]; then
		log_done "${prefix}" 'Folder not writable. Skipping.'
		return 0
	fi

	# Work through all the desktop files in the given path.
	for file in "${path}"/*.desktop; do
		process_file "${file}" "${force}" "${verbose}" "${prefix}"
	done

	log_done "${prefix}"
	return 0
}

function process_paths() {
	local force="${1}"
	local verbose="${2}"
	local prefix="${3}>"
	shift 3

	log_info "${prefix}" "Processing ${#} paths."

	for path in "${@}"; do
		process_path "${path}" "${force}" "${verbose}" "${prefix}"
	done

	log_done "${prefix}"
}

# Check if the 'convert' command from ImageMagick is available.
if ! builtin type -P convert &>/dev/null; then
	echo >&2 "< ImageMagick is required to convert the svgs."
	exit 1
fi

force=false
verbose=false

# Check for flags
for arg in "${@}"; do
	case "${arg}" in

		--force)
			force=true
			;;

		--debug)
			verbose=true
			;;

	esac
done

log_info '' 'Starting path processing.'

process_paths "${force}" "${verbose}" '' \
	~/.local/share/applications \
	/var/lib/snapd/desktop/applications \
	/usr/local/share/applications \
	/usr/share/applications

log_done ''
