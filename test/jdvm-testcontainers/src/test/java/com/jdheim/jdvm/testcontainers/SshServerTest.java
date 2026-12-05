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

package com.jdheim.jdvm.testcontainers;

import static com.jdheim.jdvm.testcontainers.constant.TestConstants.IMAGE_USER;
import static com.jdheim.jdvm.testcontainers.constant.TestConstants.USER_HOME;
import static org.assertj.core.api.Assertions.assertThat;

import java.util.Map;
import com.jdheim.jdvm.testcontainers.docker.DockerExecutor;
import com.jdheim.jdvm.testcontainers.setup.JDVMInstance;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

/**
 * SSH Server Tests: runs a separate JDVM container with the opt-in SSH Server enabled (SSH_SERVER=true)
 */
@TestMethodOrder(MethodOrderer.MethodName.class)
class SshServerTest {

    private static final String HOST_KEYS_DIR = USER_HOME + "/.config/jdvm/ssh-host-keys";

    private static final String TEST_KEY = USER_HOME + "/.ssh/jdvm-test-key";

    private static final String SSH = "ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "
            + "-o LogLevel=ERROR -o IdentitiesOnly=yes ";

    private static JDVMInstance jdvm;

    @BeforeAll
    static void startJDVMWithSshServer() {
        jdvm = JDVMInstance.start(Map.of("HEADLESS", Boolean.TRUE.toString(), "SSH_SERVER", Boolean.TRUE.toString()));
    }

    @AfterAll
    static void stopJDVMWithSshServer() {
        if (jdvm != null) {
            jdvm.close();
        }
    }

    private static DockerExecutor.CommandStep executor() {
        return jdvm.executor();
    }

    @Test
    void testSshServerService() {
        String isEnabled = executor().run("systemctl is-enabled ssh.service").exec();
        assertThat(isEnabled).isEqualTo("enabled");

        String isActive = executor().run("systemctl is-active ssh.service").exec();
        assertThat(isActive).isEqualTo("active");

        String subState = executor().run("systemctl show -p SubState ssh.service").exec();
        assertThat(subState).isEqualTo("SubState=running");

        String isSocketActive = executor().run("systemctl is-active ssh.socket").justExec();
        assertThat(isSocketActive).isEqualTo("inactive");
    }

    @Test
    void testSshServerConfig() {
        String sshdConfig = executor().run("sudo sshd -T").exec();
        assertThat(sshdConfig).contains(
                "permitrootlogin no",
                "passwordauthentication no",
                "kbdinteractiveauthentication no",
                "permitemptypasswords no",
                "pubkeyauthentication yes",
                "allowusers " + IMAGE_USER,
                "maxauthtries 3",
                "logingracetime 30",
                "x11forwarding no",
                "hostkey " + HOST_KEYS_DIR + "/ssh_host_ed25519_key");
        assertThat(sshdConfig).doesNotContain("ssh_host_ecdsa_key", "ssh_host_rsa_key");
    }

    @Test
    void testSshHostKey() {
        String buildTimeHostKeys = executor().run("find /etc/ssh -maxdepth 1 -name 'ssh_host_*'").justExec();
        assertThat(buildTimeHostKeys).isEmpty();

        String hostKeysDir = executor().run("sudo stat -c '%a %U' " + HOST_KEYS_DIR).exec();
        assertThat(hostKeysDir).isEqualTo("700 root");

        String hostKeys = executor().run("sudo ls " + HOST_KEYS_DIR).exec();
        assertThat(hostKeys).isEqualTo("ssh_host_ed25519_key\nssh_host_ed25519_key.pub");

        String privateKey = executor().run("sudo stat -c '%a %U' " + HOST_KEYS_DIR + "/ssh_host_ed25519_key").exec();
        assertThat(privateKey).isEqualTo("600 root");

        String publicKey = executor().run("sudo cut -d ' ' -f 2 " + HOST_KEYS_DIR + "/ssh_host_ed25519_key.pub").exec();
        String servedKey = executor().run("ssh-keyscan -t ed25519 localhost 2>/dev/null | awk '$2 == \"ssh-ed25519\" { print $3 }'").exec();
        assertThat(servedKey).isNotEmpty().isEqualTo(publicKey);
    }

    @Test
    void testAuthorizedKeys() {
        String authorizedKeys = executor().run("stat -c '%a %U' " + USER_HOME + "/.ssh/authorized_keys").exec();
        assertThat(authorizedKeys).isEqualTo("600 " + IMAGE_USER);
    }

    @Test
    void testOnlyPublicKeyAuthenticationOffered() {
        String methods = executor().run(SSH + "-v -o PubkeyAuthentication=no localhost true 2>&1"
                + " | grep -m 1 'Authentications that can continue'").justExec();
        assertThat(methods).endsWith("Authentications that can continue: publickey");
    }

    @Test
    void testPublicKeyLogin() {
        executor().run("ssh-keygen -q -t ed25519 -N '' -f " + TEST_KEY + " && cat " + TEST_KEY + ".pub >> ~/.ssh/authorized_keys")
                .exec();

        String user = executor().run(SSH + "-i " + TEST_KEY + " " + IMAGE_USER + "@localhost whoami").exec();
        assertThat(user).isEqualTo(IMAGE_USER);

        executor().run(SSH + "-i " + TEST_KEY + " root@localhost true").execShouldFail();
    }

}
