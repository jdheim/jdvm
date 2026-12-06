/*
 * Copyright 2024 JDHeim.com
 * SPDX-License-Identifier: Apache-2.0
 */

package com.jdheim.jdvm.testcontainers.constant;

import static com.jdheim.jdvm.testcontainers.property.FileProperties.MAVEN;

/**
 * Common constants for Tests
 */
public final class TestConstants {

    /** Hostname for Tests */
    public static final String HOSTNAME = "%s-test".formatted(MAVEN.getProperty("image.name"));

    /** Image Tag */
    public static final String IMAGE_TAG = "%s/%s:%s%s".formatted(MAVEN.getProperty("image.namespace"),
            MAVEN.getProperty("image.name"), MAVEN.getProperty("image.version"), MAVEN.getProperty("image.tag.ea"));

    /** Image User */
    public static final String IMAGE_USER = MAVEN.getProperty("image.user");

    /** Root User */
    public static final String ROOT_USER = "root";

    /** Image User Id */
    public static final String IMAGE_USER_ID = MAVEN.getProperty("image.user.uid");

    /** Root User Id */
    public static final String ROOT_USER_ID = "0";

    /** User Home directory */
    public static final String USER_HOME = "/home/%s".formatted(IMAGE_USER);

    /** Root Home directory */
    public static final String ROOT_HOME = "/root";

    private TestConstants() {
        throw new AssertionError();
    }

}
