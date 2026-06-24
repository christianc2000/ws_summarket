package com.summarket.system.common.persistence;

import java.security.SecureRandom;

public final class PublicIdGenerator {

    private static final String CHARS =
            "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
    private static final SecureRandom RANDOM = new SecureRandom();

    private PublicIdGenerator() {
    }

    public static String generate() {
        StringBuilder builder = new StringBuilder(15);
        for (int i = 0; i < 15; i++) {
            builder.append(CHARS.charAt(RANDOM.nextInt(CHARS.length())));
        }
        return builder.toString();
    }
}
