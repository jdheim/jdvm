/*
 * Copyright 2024 JDHeim.com
 * SPDX-License-Identifier: Apache-2.0
 */

package com.jdheim.jdvm.testcontainers.setup;

import java.util.Map;
import com.jdheim.jdvm.testcontainers.docker.DockerExecutor;
import org.testcontainers.containers.GenericContainer;

/**
 * The JDVMSshServerContainer class provides a pre-configured singleton Docker container
 * with the opt-in SSH Server enabled (SSH_SERVER=true).
 * It is separate from {@link JDVMContainer}, which runs with default settings (SSH Server disabled).
 */
public class JDVMSshServerContainer {

    private static final JDVMInstance JDVM = JDVMInstance.start(
            Map.of("HEADLESS", Boolean.TRUE.toString(), "SSH_SERVER", Boolean.TRUE.toString()));

    static {
        Runtime.getRuntime().addShutdownHook(Thread.ofVirtual().unstarted(JDVM::close));
    }

    /**
     * Provides access to the pre-configured JDVM container with the SSH Server enabled.
     * This container is a singleton instance and is started during class initialization.
     */
    protected static GenericContainer<?> getJDVM() {
        return JDVM.getContainer();
    }

    /**
     * Provides a command execution step for interacting with the JDVM container with the SSH Server enabled.
     * This method initializes a fluent API for defining and executing shell commands within the container.
     */
    protected static DockerExecutor.CommandStep getJDVMExecutor() {
        return JDVM.executor();
    }

}
