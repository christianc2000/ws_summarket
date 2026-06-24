package com.summarket.system.auth.security.dto;

import java.util.List;

public record UserProfile(String id, String email, String displayName, List<String> permissions) {}
