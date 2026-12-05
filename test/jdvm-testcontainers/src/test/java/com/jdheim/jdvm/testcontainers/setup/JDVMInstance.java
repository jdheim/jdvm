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

import static com.jdheim.jdvm.testcontainers.constant.TestConstants.HOSTNAME;
import static com.jdheim.jdvm.testcontainers.constant.TestConstants.IMAGE_TAG;

import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import com.github.dockerjava.api.DockerClient;
import com.github.dockerjava.api.model.Mount;
import com.github.dockerjava.api.model.MountType;
import com.jdheim.jdvm.testcontainers.docker.DockerExecutor;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.wait.strategy.Wait;
import org.testcontainers.DockerClientFactory;
import org.testcontainers.utility.DockerImageName;

/**
 * A started JDVM container with its own containerd and docker volumes.
 * Closing it stops the container and removes the volumes.
 */
public final class JDVMInstance implements AutoCloseable {

    private final String containerdVolume = "jdvm-testcontainers-containerd-" + UUID.randomUUID();

    private final String dockerVolume = "jdvm-testcontainers-docker-" + UUID.randomUUID();

    private final GenericContainer<?> container;

    @SuppressWarnings("resource")
    private JDVMInstance(Map<String, String> env) {
        container = new GenericContainer<>(DockerImageName.parse(IMAGE_TAG)).withPrivilegedMode(true)
                .withCreateContainerCmdModifier(cmd -> {
                    cmd.withHostName(HOSTNAME);
                    cmd.getHostConfig().withMounts(List.of(
                            new Mount().withType(MountType.VOLUME).withSource(containerdVolume).withTarget("/var/lib/containerd"),
                            new Mount().withType(MountType.VOLUME).withSource(dockerVolume).withTarget("/var/lib/docker")));
                })
                .withEnv(env)
                .waitingFor(Wait.forHealthcheck().withStartupTimeout(Duration.ofSeconds(5 * 60)));
    }

    /**
     * Creates and starts a JDVM container with the given environment variables.
     */
    public static JDVMInstance start(Map<String, String> env) {
        JDVMInstance instance = new JDVMInstance(env);
        try {
            instance.container.start();
        } catch (RuntimeException e) {
            try {
                instance.close();
            } catch (RuntimeException closeException) {
                e.addSuppressed(closeException);
            }
            throw e;
        }
        return instance;
    }

    public GenericContainer<?> getContainer() {
        return container;
    }

    /**
     * Provides a command execution step for interacting with this JDVM container.
     */
    public DockerExecutor.CommandStep executor() {
        return DockerExecutor.in(container);
    }

    @Override
    public void close() {
        try {
            container.stop();
        } finally {
            // The global DockerClient is managed by Testcontainers and must not be closed
            DockerClient dockerClient = DockerClientFactory.instance().client();
            try {
                dockerClient.removeVolumeCmd(containerdVolume).exec();
            } finally {
                dockerClient.removeVolumeCmd(dockerVolume).exec();
            }
        }
    }

}
