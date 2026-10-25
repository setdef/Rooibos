# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

# Helpers for end-to-end tests that drive an app through a pseudo-terminal.
# See doc/contributors/e2e_pty.md.
module PTYTestHelper
  # Drains +pty_out+ into +buffer+ on a background thread, so the app never
  # blocks on a full PTY buffer. Returns the reader thread and a queue that
  # receives an entry per chunk read and is closed when the PTY reaches EOF.
  def drain_pty(pty_out, buffer)
    arrivals = Thread::Queue.new
    reader = Thread.new do
      loop do
        buffer << pty_out.read_nonblock(4096)
        arrivals << true
      rescue IO::WaitReadable
        pty_out.wait_readable(0.1)
      rescue EOFError, Errno::EIO
        break
      end
    ensure
      arrivals.close
    end
    [reader, arrivals]
  end

  # Blocks until +text+ appears in +buffer+, which drain_pty fills. Fails the
  # test with the output so far if the app exits first or +timeout+ seconds
  # pass. Booting a generated app is slow under load, so wait for something
  # it draws rather than for a fixed time.
  def wait_for_pty_output(buffer, arrivals, text, timeout: 60)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    until buffer.include?(text)
      remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
      next if remaining.positive? && arrivals.pop(timeout: remaining)
      next if buffer.include?(text)

      reason = (arrivals.closed? && arrivals.empty?) ? "the app exited" : "#{timeout} seconds passed"
      flunk "Expected PTY output to include #{text.inspect}, but #{reason}. Output:\n#{buffer}"
    end
  end

  # Kills and reaps +pid+ if it is still running, so a failing test does not
  # leave the app behind. Does nothing once the test has reaped it, so a
  # recycled pid is never signaled.
  def reap_pty_app(pid)
    return if Process.waitpid(pid, Process::WNOHANG)

    Process.kill("KILL", pid)
    Process.wait(pid)
  rescue Errno::ECHILD
    nil
  end
end
