#!/usr/bin/env bash
# Displays environment variables along with any values overridden from parent
# processes.
set -e

# ANSI colour codes.
cr="\033[31m"
cg="\033[32m"
cy="\033[33m"
cb="\033[34m"
cx="\033[0m"

function read_env() {
	sudo cat "/proc/${1}/environ" \
		| tr '\0' '\n' \
		| sort
}

function read_envs() {
	local parent_pid
	local parent_vars
	local pid
	local vars
	local vars_del
	local vars_dup
	local vars_new

	pid="${1?An input PID is required}"

	# Recurse to parent processes to get best ordering.
	parent_pid=$(ps -o ppid= -p "${pid}" | tr -d ' ')
	if [[ "${parent_pid}" -gt 1 ]]; then
		parent_vars="$(read_envs "${parent_pid}")"
	fi

	# Print the header as soon as we're back to make sure we know where we are if
	# any errors get thrown.
	printf >&2 "${cb}----- %s (%s) -----${cx}\n" "${pid}" "$(sudo cat "/proc/${pid}/comm")"

	# Get the vars for this pid
	vars="$(read_env "${pid}")"

	# Determine and print unset variables to stderr (so they don't propagate).
	vars_del="$(comm -13 \
		<(printf '%s\n' "${vars}") \
		<(printf '%s\n' "${parent_vars}") \
		| sed -E 's/=.+$/=(unset)/g')"
	if [[ -n "${vars_del}" ]]; then
		printf >&2 "${cr}%s${cx}\n" "${vars_del}"
	fi

	# Determine and print duplicated variables to stderr.
	vars_dup="$(comm -12 \
		<(printf '%s\n' "${vars}") \
		<(printf '%s\n' "${parent_vars}") \
		| sed -E 's/=.+$/=(unchanged)/g')"
	if [[ -n "${vars_dup}" ]]; then
		printf >&2 "${cy}%s${cx}\n" "${vars_dup}"
	fi

	# Determine and print added variables to stdout (so they do propagate).
	vars_new="$(comm -23 \
		<(printf '%s\n' "${vars}") \
		<(printf '%s\n' "${parent_vars}"))"
	if [[ -n "${vars_new}" ]]; then
		printf >&2 "${cg}%s${cx}\n" "${vars_new}"
	fi

	if [[ -n "${vars}" ]]; then
		printf '%s\n' "${vars}"
	fi

}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
	read_envs "${PPID}" >/dev/null
fi
