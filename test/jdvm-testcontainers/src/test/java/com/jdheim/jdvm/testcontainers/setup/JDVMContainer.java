/*
 * © 2024-2026 JDHeim.com
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     https://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

package com.jdheim.jdvm.testcontainers.setup;

import java.util.Map;
import com.jdheim.jdvm.testcontainers.docker.DockerExecutor;
import org.testcontainers.containers.GenericContainer;

/**
 * The JDVMContainer class provides a pre-configured singleton Docker container.
 * It ensures that the necessary setup is applied when the container is started.
 * The container runs with default settings, so optional features (e.g. SSH Server) are disabled.
 */
public class JDVMContainer {

    private static final JDVMInstance JDVM = JDVMInstance.start(Map.of("HEADLESS", Boolean.TRUE.toString()));

    static {
        Runtime.getRuntime().addShutdownHook(Thread.ofVirtual().unstarted(JDVM::close));
    }

    /**
     * Provides access to the pre-configured JDVM container.
     * This container is a singleton instance and is started during class initialization to
     * ensure it is running and ready for use in related operations and tests.
     */
    protected static GenericContainer<?> getJDVM() {
        return JDVM.getContainer();
    }

    /**
     * Provides a command execution step for interacting with the pre-configured JDVM container.
     * This method initializes a fluent API for defining and executing shell commands within the container.
     */
    protected static DockerExecutor.CommandStep getJDVMExecutor() {
        return JDVM.executor();
    }

}
