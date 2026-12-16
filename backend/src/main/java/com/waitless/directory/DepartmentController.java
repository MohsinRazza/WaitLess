package com.waitless.directory;

import java.util.List;
import java.util.UUID;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.waitless.directory.DirectoryDtos.DepartmentDto;
import com.waitless.directory.DirectoryDtos.DoctorDto;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/departments")
@RequiredArgsConstructor
public class DepartmentController {

    private final DirectoryService directoryService;

    @GetMapping
    public List<DepartmentDto> listDepartments(@RequestParam(name = "q", required = false) String query) {
        return directoryService.listDepartments(query);
    }

    @GetMapping("/{departmentId}/doctors")
    public List<DoctorDto> listDepartmentDoctors(
            @PathVariable UUID departmentId,
            @RequestParam(name = "q", required = false) String query,
            @RequestParam(name = "availableOnly", defaultValue = "false") boolean availableOnly
    ) {
        return directoryService.listDoctors(departmentId, null, null, query, availableOnly);
    }
}
